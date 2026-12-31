#!/usr/bin/env bash
#
# INV-0005: run and cancel native tools.
#
# Build the runner in runner/, make the reference hello with cc directly,
# reproduce compile and link through the runner in two execution roots, then
# run the fixtures: a filename with spaces, large concurrent streams, exit 7,
# a missing output, a signal, a cancelled job with a sleeping child, and an
# environment sentinel.
#
# Usage: run.sh
#   SPIKE_WORK=DIR  reuse the checkout and seed from INV-0001 in DIR
#
# Needs git, curl, jq, sha256sum, awk, cc, timeout, pgrep and clang (16 or
# newer) on PATH. Runs only the fixtures in fixtures/.
# Prints one line: RESULT INV-0005 PASS|FAIL|BLOCKED

set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=spikes/lib.sh
source "${HERE}/../lib.sh"

readonly FLOOD_BYTES=8388608
readonly GUARD=60

BIN=""
ROOT=""
ROWS=""
FAILED=""
TOOLPATH=""
N=0

field() { awk -F'\t' -v k="$2" '$1 == k { print $2; exit }' "$1"; }

# job NAME [RUNNER-ARG...] -- ARGV...: run one job through the runner in a
# fresh staging directory. Sets JOB (its directory) and RC. A guard timeout
# turns a deadlock into a failure.
JOB=""
RC=0
job() {
  local name="$1"
  shift
  JOB="${ROOT}/job/${name}"
  rm -rf "${JOB}"
  mkdir -p "${JOB}/stage" "${JOB}/dest"
  if [[ -d "${ROOT}/seed/${name}" ]]; then cp -a "${ROOT}/seed/${name}/." "${JOB}/stage/"; fi
  RC=0
  timeout "${GUARD}" "${BIN}" --stage "${JOB}/stage" --dest "${JOB}/dest" --env "PATH=${TOOLPATH}" \
    --stdout "${JOB}/stdout" --stderr "${JOB}/stderr" "$@" > "${JOB}/report" 2> "${JOB}/runner.stderr" || RC=$?
}

# seed NAME FILE...: files to place in the staging directory of job NAME.
seed() {
  local name="$1"
  shift
  mkdir -p "${ROOT}/seed/${name}"
  cp -a "$@" "${ROOT}/seed/${name}/"
}

# row FIXTURE EXPECTED OBSERVED PROBLEM
row() {
  local verdict="ok"
  if [[ -n "$4" ]]; then
    verdict="MISMATCH: $4"
    FAILED="${FAILED} $1"
  fi
  N=$((N + 1))
  printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "${verdict}" >> "${ROWS}"
}

status() { printf '%s %s' "$(field "${JOB}/report" status)" "$(field "${JOB}/report" detail)" | sed 's/ $//'; }

hello() {
  local ref="${ROOT}/reference" problem=""
  mkdir -p "${ref}"
  printf '%s\n' '#include <stdio.h>' 'int main(void) { puts("hello"); return 0; }' > "${ref}/hello.c"
  (cd "${ref}" && cc -c hello.c -o hello.o && cc hello.o -o hello) || problem="the reference build failed"
  [[ "$("${ref}/hello" 2> /dev/null)" == "hello" ]] || problem="the reference hello did not print hello"
  row "Reference build with cc" "hello on stdout" "$("${ref}/hello" 2>&1)" "${problem}"

  # Compile in one root. Only hello.c goes in and only hello.o comes out.
  seed compile "${ref}/hello.c"
  job compile --out hello.o -- cc -c hello.c -o hello.o
  problem=""
  [[ "${RC}" -eq 0 ]] || problem="compile exited ${RC}: $(head -c 300 "${JOB}/stderr" 2> /dev/null)"
  [[ "$(command ls "${JOB}/dest" 2> /dev/null)" == "hello.o" ]] || problem="${problem} the compile root did not yield exactly hello.o"
  [[ ! -e "${JOB}/stage" ]] || problem="${problem} the staging directory was left behind"
  row "Compile through the runner" "ok, hello.o only" "$(status), $(command ls "${JOB}/dest" | tr '\n' ' ')" "${problem}"
  local compiled="${JOB}/dest/hello.o"

  # Link in a second root that holds only the declared artifact.
  seed link "${compiled}"
  job link --out hello -- cc hello.o -o hello
  problem=""
  [[ "${RC}" -eq 0 ]] || problem="link exited ${RC}: $(head -c 300 "${JOB}/stderr" 2> /dev/null)"
  [[ "$("${JOB}/dest/hello" 2> /dev/null)" == "hello" ]] || problem="${problem} the linked program did not print hello"
  row "Link through the runner" "ok, hello prints hello" "$(status), $("${JOB}/dest/hello" 2>&1)" "${problem}"

  local same_o="differs" same_exe="differs"
  cmp -s "${compiled}" "${ref}/hello.o" && same_o="identical"
  cmp -s "${JOB}/dest/hello" "${ref}/hello" && same_exe="identical"
  row "Compare with the reference" "recorded, not required" "hello.o ${same_o}, hello ${same_exe}" ""
}

fixtures() {
  local problem pid marker

  # A filename containing spaces, passed as one argument.
  mkdir -p "${ROOT}/tmp"
  printf 'spaced\n' > "${ROOT}/tmp/two words.txt"
  seed spaces "${ROOT}/tmp/two words.txt"
  job spaces -- cat "two words.txt"
  problem=""
  [[ "${RC}" -eq 0 && "$(cat "${JOB}/stdout")" == "spaced" ]] || problem="exit ${RC}, stdout $(head -c 80 "${JOB}/stdout" 2> /dev/null)"
  row "Filename containing spaces" "ok, file contents on stdout" "$(status), $(cat "${JOB}/stdout" 2> /dev/null)" "${problem}"

  # Large concurrent stdout and stderr.
  seed flood "${HERE}/fixtures/flood.sh"
  job flood -- sh flood.sh "${FLOOD_BYTES}"
  problem=""
  [[ "${RC}" -ne 124 ]] || problem="the runner hit the ${GUARD} second guard: stream deadlock"
  [[ "$(field "${JOB}/report" stdout_bytes)" == "${FLOOD_BYTES}" ]] || problem="${problem} stdout had $(field "${JOB}/report" stdout_bytes) bytes"
  [[ "$(field "${JOB}/report" stderr_bytes)" == "${FLOOD_BYTES}" ]] || problem="${problem} stderr had $(field "${JOB}/report" stderr_bytes) bytes"
  [[ "$(tr -d 'o' < "${JOB}/stdout" | wc -c)" -eq 0 && "$(tr -d 'e' < "${JOB}/stderr" | wc -c)" -eq 0 ]] || problem="${problem} the streams were mixed"
  row "Large concurrent stdout and stderr" "ok, ${FLOOD_BYTES} bytes on each, not mixed" \
    "$(status), $(field "${JOB}/report" stdout_bytes) and $(field "${JOB}/report" stderr_bytes)" "${problem}"

  # Exit status is preserved.
  job exit7 -- sh -c 'printf before; exit 7'
  problem=""
  [[ "${RC}" -eq 7 && "$(status)" == "exit 7" ]] || problem="runner exited ${RC} with $(status)"
  [[ "$(cat "${JOB}/stdout")" == "before" ]] || problem="${problem} output before the failure was lost"
  row "Fail with exit 7" "exit 7, output kept" "$(status), runner exit ${RC}" "${problem}"

  # Zero exit without the declared output.
  job missing --out out.txt -- true
  problem=""
  [[ "${RC}" -eq 125 && "$(status)" == "missing-output out.txt" ]] || problem="runner exited ${RC} with $(status)"
  [[ -z "$(command ls "${JOB}/dest")" ]] || problem="${problem} something was promoted"
  row "Return zero without an output" "rejected: missing-output out.txt" "$(status), runner exit ${RC}" "${problem}"

  # An undeclared file does not cross.
  job undeclared --out wanted.txt -- sh -c 'printf w > wanted.txt; printf x > extra.txt'
  problem=""
  [[ "${RC}" -eq 0 && "$(command ls "${JOB}/dest" | tr '\n' ' ')" == "wanted.txt " ]] || problem="dest holds $(command ls "${JOB}/dest" | tr '\n' ' ')"
  row "Write an undeclared file" "only wanted.txt is promoted" "$(status), $(command ls "${JOB}/dest" | tr '\n' ' ')" "${problem}"

  # Death by signal is reported as a signal.
  job signal -- sh -c 'kill -TERM $$'
  problem=""
  [[ "${RC}" -eq 143 && "$(status)" == "signal 15" ]] || problem="runner exited ${RC} with $(status)"
  row "Die from a signal" "signal 15" "$(status), runner exit ${RC}" "${problem}"

  # A program that does not exist.
  job absent -- no-such-program-bb
  problem=""
  [[ "${RC}" -eq 126 && "$(field "${JOB}/report" status)" == "spawn-error" ]] || problem="runner exited ${RC} with $(status)"
  row "Run a program that does not exist" "spawn-error" "$(status)" "${problem}"

  # Cancel a job whose child is asleep.
  marker="31$((RANDOM % 900 + 100))"
  seed cancel "${HERE}/fixtures/sleeper.sh"
  JOB="${ROOT}/job/cancel"
  rm -rf "${JOB}"
  mkdir -p "${JOB}/stage" "${JOB}/dest"
  cp -a "${ROOT}/seed/cancel/." "${JOB}/stage/"
  timeout "${GUARD}" "${BIN}" --stage "${JOB}/stage" --dest "${JOB}/dest" --env "PATH=${TOOLPATH}" \
    --out partial.out --cancel-file "${JOB}/cancel" -- sh sleeper.sh "${marker}" "${JOB}/started" \
    > "${JOB}/report" 2> "${JOB}/runner.stderr" &
  pid=$!
  problem=""
  for _ in $(seq 1 500); do [[ -e "${JOB}/started" ]] && break; sleep 0.01; done
  [[ -e "${JOB}/started" ]] || problem="the fixture never started"
  local before
  before="$(pgrep -f "sleep ${marker}" | wc -l)"
  [[ "${before}" -eq 1 ]] || problem="${problem} expected one sleeping child before the cancel, saw ${before}"
  : > "${JOB}/cancel"
  RC=0
  wait "${pid}" || RC=$?
  sleep 0.2
  local group survivors
  group="$(field "${JOB}/report" pid)"
  survivors="$(pgrep -g "${group}" | wc -l)"
  [[ "${RC}" -eq 124 && "$(status)" == "cancelled" ]] || problem="${problem} runner exited ${RC} with $(status)"
  [[ "${survivors}" -eq 0 ]] || problem="${problem} ${survivors} processes survive in group ${group}"
  [[ "$(pgrep -f "sleep ${marker}" | wc -l)" -eq 0 ]] || problem="${problem} the sleeping child survived"
  [[ ! -e "${JOB}/stage" ]] || problem="${problem} the staging directory was left behind"
  [[ -z "$(command ls "${JOB}/dest")" ]] || problem="${problem} a partial output was promoted"
  row "Cancel a job with a sleeping child" "cancelled, no survivors, staging removed, nothing promoted" \
    "$(status), ${before} child before, ${survivors} in group after, staging $([[ -e "${JOB}/stage" ]] && echo left || echo removed)" "${problem}"

  # Control: the same fixture, killed without its group, leaves the child.
  marker="32$((RANDOM % 900 + 100))"
  mkdir -p "${ROOT}/control"
  (cd "${ROOT}/control" && exec sh "${HERE}/fixtures/sleeper.sh" "${marker}" "${ROOT}/control/started") &
  pid=$!
  for _ in $(seq 1 500); do [[ -e "${ROOT}/control/started" ]] && break; sleep 0.01; done
  kill -KILL "${pid}"
  wait "${pid}" 2> /dev/null
  sleep 0.2
  survivors="$(pgrep -f "sleep ${marker}" | wc -l)"
  problem=""
  [[ "${survivors}" -eq 1 ]] || problem="expected the child to survive a kill of its parent alone, saw ${survivors}"
  pkill -f "sleep ${marker}" || true
  row "Control: kill the parent alone" "the sleeping child survives" "${survivors} survivor" "${problem}"

  # The environment is exactly what was listed.
  BB_SENTINEL=leak job env --env BB_LISTED=yes -- env
  problem=""
  grep -q '^BB_SENTINEL=' "${JOB}/stdout" && problem="the sentinel leaked into the job"
  grep -q '^BB_LISTED=yes$' "${JOB}/stdout" || problem="${problem} a listed variable was missing"
  row "Unlisted environment sentinel" "absent; only listed variables present" \
    "$(cut -d= -f1 "${JOB}/stdout" | sort | tr '\n' ' ')" "${problem}"

  # Control: the sentinel is seen when it is listed.
  job env-control --env BB_SENTINEL=leak -- env
  problem=""
  grep -q '^BB_SENTINEL=leak$' "${JOB}/stdout" || problem="the check cannot see a listed sentinel"
  row "Control: list the sentinel" "present" "$(grep -c '^BB_SENTINEL=' "${JOB}/stdout") line" "${problem}"

  # A job that exits zero and leaves a child holding its pipes.
  seed linger "${HERE}/fixtures/lingerer.sh"
  local start end
  start="$(date +%s.%N)"
  marker="3.$((RANDOM % 900 + 100))"
  job linger -- sh lingerer.sh "${marker}"
  end="$(date +%s.%N)"
  survivors="$(pgrep -f "sleep ${marker}" | wc -l)"
  row "Exit zero and leave a child holding the pipes" "recorded, not required" \
    "$(status) after $(awk -v a="${start}" -v b="${end}" 'BEGIN { printf "%.1f", b - a }') s for a 3 s child, ${survivors} child left running" ""
  pkill -f "sleep ${marker}" || true

  # Output that is not UTF-8.
  job bytes -- sh -c 'printf "\377\376ok"'
  row "Write bytes that are not UTF-8" "recorded, not required" \
    "$(status), $(field "${JOB}/report" stdout_bytes) bytes reported for 4 written" ""
}

main() {
  if ! need git curl jq sha256sum awk cc timeout pgrep clang; then
    result INV-0005 BLOCKED "a required tool is missing"
    return 0
  fi

  local work logs src seed trial tool dir
  work="$(work_dir)"
  logs="${work}/logs/inv-0005"
  src="${work}/blood-upstream"
  seed="${work}/seed"
  trial="${work}/trial/inv-0005"
  rm -rf "${logs}" "${trial}"
  mkdir -p "${logs}" "${trial}"
  printf 'work: %s\n' "${work}"

  # The host toolchain is a local dependency: the job PATH is the directories
  # of the tools the fixtures name, and nothing else.
  for tool in cc sh cat env head tr sleep true; do
    dir="$(dirname "$(type -P "${tool}")")"
    case ":${TOOLPATH}:" in
      *":${dir}:"*) ;;
      *) TOOLPATH="${TOOLPATH:+${TOOLPATH}:}${dir}" ;;
    esac
  done
  {
    printf 'cc\t%s\n' "$(readlink -f "$(command -v cc)")"
    printf 'cc version\t%s\n' "$(cc --version | head -n 1)"
    printf 'job PATH\t%s\n' "${TOOLPATH}"
    printf 'kernel\t%s\n' "$(uname -sr)"
  } > "${logs}/toolchain.txt"

  upstream_checkout "${src}" || { result INV-0005 BLOCKED "no upstream checkout"; return 0; }
  seed_install "${src}" "${seed}" > /dev/null || { result INV-0005 BLOCKED "no seed compiler"; return 0; }
  local hostpath="${PATH}"
  export PATH="${seed}/bin:${PATH}"
  export BLOOD_CACHE_DIR="${work}/cache/inv-0005"
  rm -rf "${BLOOD_CACHE_DIR}"

  cp -R "${HERE}/runner" "${trial}/runner"
  BIN="${trial}/runner-bin"
  ROOT="${trial}/state"
  ROWS="${logs}/lifecycle.tsv"
  mkdir -p "${ROOT}"
  (
    cd "${trial}/runner" || exit 1
    rc=0
    step "${logs}" check blood check || rc=1
    step "${logs}" lint blood lint || true
    step "${logs}" build blood build runner.main -o "${BIN}" || rc=1
    exit "${rc}"
  ) || FAILED="${FAILED} compile"
  export PATH="${hostpath}"
  if [[ ! -x "${BIN}" ]]; then
    result INV-0005 FAIL "the runner did not build"
    return 1
  fi

  printf 'fixture\texpected\tobserved\tverdict\n' > "${ROWS}"
  hello
  fixtures

  printf '== lifecycle: %s rows, %s mismatches\n' "${N}" "$(grep -c MISMATCH "${ROWS}" || true)"
  grep MISMATCH "${ROWS}" | sed 's/^/   /' || true
  printf 'logs: %s\n' "${logs}"

  if [[ -n "${FAILED}" ]]; then
    result INV-0005 FAIL "failed:${FAILED}"
    return 1
  fi
  result INV-0005 PASS
}

main "$@"
