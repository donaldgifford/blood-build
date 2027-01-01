#!/usr/bin/env bash
#
# The exit tests of M1, run against the bb program: clean parity, no-op,
# relocation, cancellation and recovery, with the failure paths and exit
# statuses around them.
#
# Every build runs in a copy of a fixture under WORK. Nothing is built in the
# repository.
#
# Usage: run.sh BB REPO WORK
#   BB    the bb program, built from cmd/bb
#   REPO  the repository root, for fixtures/hello and tests/m1/cancel
#   WORK  a scratch directory outside the repository. It is emptied first.
#
# Needs cc, sh, cmp, find, sort, pgrep and sleep on PATH. Prints the results
# to WORK/m1.tsv, then RESULT M1 PASS or RESULT M1 FAIL, and exits 1 on FAIL.

set -uo pipefail

readonly OUTPUTS="gen/greeting.h obj/main.o bin/hello"
readonly POINTS="mid-blob before-install after-install after-install-sync mid-manifest before-commit after-commit after-commit-sync"
readonly ACTIONS="greeting object hello"

BB=""
REPO=""
ROOT=""
ROWS=""
N=0
BAD=0
RC=0

err() { printf '%s\n' "$*" >&2; }

# row TEST CHECK EXPECTED OBSERVED PROBLEM: record one result. An empty PROBLEM is a match.
row() {
  local verdict="MATCH"
  if [[ -n "$5" ]]; then
    verdict="MISMATCH: $5"
    BAD=$((BAD + 1))
  fi
  N=$((N + 1))
  printf '%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4" "${verdict}" >> "${ROWS}"
}

# fresh NAME: a new copy of the hello fixture. Prints its path.
fresh() {
  local dir="${ROOT}/$1"
  rm -rf "${dir}"
  mkdir -p "${dir}"
  cp "${REPO}/fixtures/hello/gen.sh" "${REPO}/fixtures/hello/main.c" "${REPO}/fixtures/hello/bb.json" "${dir}/"
  printf '%s' "${dir}"
}

# bb DIR [ARG...]: build in DIR. Leaves stdout in DIR/.out, stderr in DIR/.err and the status in RC.
bb() {
  local dir="$1"
  shift
  RC=0
  "${BB}" build -C "${dir}" "$@" > "${dir}/.out" 2> "${dir}/.err" || RC=$?
}

# ran DIR: the actions that ran, sorted and joined with commas, or "none".
ran() {
  local names
  names="$(sed -n 's/^ran \([^ ]*\) in .*/\1/p' "$1/.out" | sort | tr '\n' ',')"
  printf '%s' "${names:-none}" | sed 's/,$//'
}

# same_outputs A B: every output of the fixture is in both, with the same
# bytes and the same executable bit. Prints the first difference or nothing.
same_outputs() {
  local out xa xb
  for out in ${OUTPUTS}; do
    if [[ ! -f "$1/${out}" || ! -f "$2/${out}" ]]; then
      printf '%s is missing' "${out}"
      return
    fi
    if ! cmp -s "$1/${out}" "$2/${out}"; then
      printf '%s differs in bytes' "${out}"
      return
    fi
    xa=no
    xb=no
    [[ -x "$1/${out}" ]] && xa=yes
    [[ -x "$2/${out}" ]] && xb=yes
    if [[ "${xa}" != "${xb}" ]]; then
      printf '%s differs in its executable bit' "${out}"
      return
    fi
  done
}

# tree DIR: every file of the workspace that is not the store or this
# script's own notes, one path a line.
tree() {
  (cd "$1" && find . -path ./.bb -prune -o -type f ! -name .out ! -name .err -print | LC_ALL=C sort)
}

# expected DIR: the outputs match the fixture's expected output manifest and
# the program prints the expected text. Prints the first difference or nothing.
expected() {
  local path exe content want
  while IFS=$'\t' read -r path exe content; do
    [[ "${path}" == "path" ]] && continue
    if [[ ! -f "$1/${path}" ]]; then
      printf '%s was not made' "${path}"
      return
    fi
    want=no
    [[ -x "$1/${path}" ]] && want=yes
    if [[ "${want}" != "${exe}" ]]; then
      printf '%s has executable bit %s, expected %s' "${path}" "${want}" "${exe}"
      return
    fi
    if [[ "${content}" != "-" ]] && ! cmp -s "$1/${path}" "${REPO}/fixtures/hello/${content}"; then
      printf '%s does not have the expected bytes' "${path}"
      return
    fi
  done < "${REPO}/fixtures/hello/expected/outputs.tsv"
  if [[ "$("$1/bin/hello" 2>&1)" != "$(cat "${REPO}/fixtures/hello/expected/stdout.txt")" ]]; then
    printf 'bin/hello printed %s' "$("$1/bin/hello" 2>&1)"
  fi
}

# leftovers DIR: staging directories and cancel files left in the store.
leftovers() {
  find "$1/.bb/stage" -mindepth 1 -maxdepth 1 2> /dev/null | wc -l | tr -d ' '
}

test_build() {
  local dir problem
  dir="$(fresh clean)"
  bb "${dir}"
  problem="$(expected "${dir}")"
  [[ "${RC}" -eq 0 ]] || problem="exit ${RC}. ${problem}"
  [[ "$(ran "${dir}")" == "greeting,hello,object" ]] || problem="${problem} ran $(ran "${dir}")"
  [[ "$(tree "${dir}" | tr '\n' ' ')" == "./bb.json ./bin/hello ./gen.sh ./gen/greeting.h ./main.c ./obj/main.o " ]] \
    || problem="${problem} the workspace holds $(tree "${dir}" | tr '\n' ' ')"
  grep -q 'host tool cc is /.*local dependency' "${dir}/.out" || problem="${problem} the output does not name cc as a local dependency"
  [[ -s "${dir}/.bb/host-tools.tsv" ]] || problem="${problem} the host tools were not recorded"
  row "Build" "the fixture, in an empty workspace" "3 ran, expected outputs, hello prints the text" \
    "exit ${RC}, ran $(ran "${dir}"), $("${dir}/bin/hello" 2>&1)" "${problem}"
}

test_parity() {
  local clean="${ROOT}/clean" warm other problem
  # A warm build after an edit and its undo equals the clean build.
  warm="$(fresh warm)"
  bb "${warm}"
  sed -i.bak 's/hello from blood-build/hello again/' "${warm}/gen.sh" && rm -f "${warm}/gen.sh.bak"
  bb "${warm}"
  problem=""
  [[ "$("${warm}/bin/hello" 2>&1)" == "hello again" ]] || problem="the edit did not reach the program: $("${warm}/bin/hello" 2>&1)"
  [[ "$(ran "${warm}")" == "greeting,hello,object" ]] || problem="${problem} ran $(ran "${warm}")"

  # A clean build of the edited sources, to compare the warm one with.
  other="$(fresh clean-edited)"
  sed -i.bak 's/hello from blood-build/hello again/' "${other}/gen.sh" && rm -f "${other}/gen.sh.bak"
  bb "${other}"
  [[ -z "$(same_outputs "${warm}" "${other}")" ]] || problem="${problem} $(same_outputs "${warm}" "${other}")"
  [[ "$(tree "${warm}")" == "$(tree "${other}")" ]] || problem="${problem} the paths differ"
  row "Clean parity" "warm build after an edit against a clean build of the edit" "same paths, bytes and executable bits" \
    "ran $(ran "${warm}"), $("${warm}/bin/hello" 2>&1)" "${problem}"

  cp "${REPO}/fixtures/hello/gen.sh" "${warm}/gen.sh"
  bb "${warm}"
  problem="$(same_outputs "${warm}" "${clean}")"
  [[ "$(tree "${warm}")" == "$(tree "${clean}")" ]] || problem="${problem} the paths differ"
  [[ "$(ran "${warm}")" == "none" ]] || problem="${problem} ran $(ran "${warm}")"
  row "Clean parity" "warm build after the edit is undone against the clean build" "same paths, bytes and executable bits, nothing ran" \
    "ran $(ran "${warm}"), $("${warm}/bin/hello" 2>&1)" "${problem}"

  # A comment does not change the object, so the link is not repeated.
  printf '// a comment\n' >> "${warm}/main.c"
  bb "${warm}"
  problem="$(same_outputs "${warm}" "${clean}")"
  [[ "$(ran "${warm}")" == "object" ]] || problem="${problem} ran $(ran "${warm}")"
  row "Clean parity" "add a comment to main.c" "only the compile runs, same outputs" "ran $(ran "${warm}")" "${problem}"

  # A deleted or damaged output is put back.
  rm "${warm}/bin/hello"
  printf 'damaged' > "${warm}/obj/main.o"
  chmod +x "${warm}/gen/greeting.h"
  bb "${warm}"
  problem="$(same_outputs "${warm}" "${clean}")"
  [[ "$(ran "${warm}")" == "none" ]] || problem="${problem} ran $(ran "${warm}")"
  row "Clean parity" "delete one output, damage one, change one's mode" "all three put back, nothing ran" "ran $(ran "${warm}")" "${problem}"
}

test_noop() {
  local dir="${ROOT}/clean" problem="" newer
  sleep 1
  : > "${ROOT}/marker"
  bb "${dir}"
  [[ "${RC}" -eq 0 ]] || problem="exit ${RC}"
  [[ "$(ran "${dir}")" == "none" ]] || problem="${problem} ran $(ran "${dir}")"
  grep -q '^bb: 3 actions, 0 ran, 3 from the store$' "${dir}/.out" || problem="${problem} the summary is $(tail -n 1 "${dir}/.out")"
  newer="$(cd "${dir}" && find gen obj bin -type f -newer "${ROOT}/marker" | tr '\n' ' ')"
  [[ -z "${newer}" ]] || problem="${problem} rewrote ${newer}"
  row "No-op" "repeat the build" "nothing runs, no output is rewritten" "ran $(ran "${dir}"), rewrote ${newer:-nothing}" "${problem}"
}

test_relocation() {
  local from="${ROOT}/clean" to="${ROOT}/moved/deeper/ws" problem="" before after
  bb "${from}" --keys
  before="$(grep '^key ' "${from}/.out")"
  mkdir -p "$(dirname "${to}")"
  cp -R "${from}" "${to}"
  bb "${to}" --keys
  after="$(grep '^key ' "${to}/.out")"
  [[ -n "${before}" && "${before}" == "${after}" ]] || problem="the keys changed"
  [[ "$(ran "${to}")" == "none" ]] || problem="${problem} ran $(ran "${to}")"
  [[ -z "$(same_outputs "${from}" "${to}")" ]] || problem="${problem} $(same_outputs "${from}" "${to}")"
  row "Relocation" "copy the workspace and its store to another path" "the same keys, nothing runs" \
    "$(printf '%s\n' "${after}" | wc -l | tr -d ' ') keys, ran $(ran "${to}")" "${problem}"

  # A fresh workspace at a third path, sharing one store that is outside both.
  local one two
  one="$(fresh shared-one)"
  two="$(fresh shared/two)"
  bb "${one}" --store "${ROOT}/shared-store" --keys
  before="$(grep '^key ' "${one}/.out")"
  bb "${two}" --store "${ROOT}/shared-store" --keys
  after="$(grep '^key ' "${two}/.out")"
  problem="$(same_outputs "${one}" "${two}")"
  [[ "${before}" == "${after}" ]] || problem="${problem} the keys changed"
  [[ "$(ran "${two}")" == "none" ]] || problem="${problem} ran $(ran "${two}")"
  row "Relocation" "a second workspace at another path with the same store" "the same keys, nothing runs, same outputs" \
    "ran $(ran "${two}")" "${problem}"
}

# cancel_with SIGNAL: start the slow fixture, wait for its child, send SIGNAL.
cancel_with() {
  local sig="$1" dir="${ROOT}/cancel-$1" seconds pid problem="" before after
  seconds="3$((RANDOM % 9000 + 1000))"
  rm -rf "${dir}"
  mkdir -p "${dir}"
  cp "${REPO}/tests/m1/cancel/bb.json" "${REPO}/tests/m1/cancel/slow.sh" "${dir}/"
  printf '%s\n' "${dir}.started" > "${dir}/started.path"
  printf '%s\n' "${seconds}" > "${dir}/sleep.seconds"
  rm -f "${dir}.started"

  # A shell without job control starts a background command with SIGINT
  # ignored, and an ignored signal never reaches bb. With job control it does not.
  set -m
  "${BB}" build -C "${dir}" > "${dir}/.out" 2> "${dir}/.err" &
  pid=$!
  set +m
  for _ in $(seq 1 1000); do
    [[ -e "${dir}.started" ]] && break
    sleep 0.01
  done
  [[ -e "${dir}.started" ]] || problem="the slow action never started"
  before="$(pgrep -f "sleep ${seconds}" | wc -l | tr -d ' ')"
  [[ "${before}" -eq 1 ]] || problem="${problem} expected one sleeping child before the signal, saw ${before}"
  kill "-${sig}" "${pid}"
  RC=0
  wait "${pid}" || RC=$?
  sleep 0.2
  after="$(pgrep -f "sleep ${seconds}" | wc -l | tr -d ' ')"
  [[ "${RC}" -eq 130 ]] || problem="${problem} exit ${RC}"
  [[ "${after}" -eq 0 ]] || problem="${problem} ${after} processes survive"
  [[ ! -e "${dir}/slow.txt" ]] || problem="${problem} a partial output reached the workspace"
  [[ "$(leftovers "${dir}")" -eq 0 ]] || problem="${problem} a staging directory was left"
  [[ -z "$(find "${dir}/.bb" -maxdepth 1 -name 'cancel.*')" ]] || problem="${problem} the cancel file was left"
  [[ "$(cat "${dir}/quick.txt" 2> /dev/null)" == "quick" ]] || problem="${problem} the finished action's output is gone"
  pkill -f "sleep ${seconds}" > /dev/null 2>&1 || true
  row "Cancellation" "SIG${sig} while an action's child sleeps" "exit 130, no process, no partial output, no staging directory" \
    "exit ${RC}, ${before} child before, ${after} after, $(leftovers "${dir}") staging directories" "${problem}"

  # The store still answers, and the build finishes once the action can.
  problem=""
  bb "${dir}" quick
  [[ "${RC}" -eq 0 && "$(ran "${dir}")" == "none" ]] || problem="the finished action was not reused: exit ${RC}, ran $(ran "${dir}")"
  printf '#!/bin/sh\nprintf done > "%s1"\n' '$' > "${dir}/slow.sh"
  bb "${dir}"
  [[ "${RC}" -eq 0 && "$(ran "${dir}")" == "slow" ]] || problem="${problem} the next build: exit ${RC}, ran $(ran "${dir}")"
  [[ "$(cat "${dir}/slow.txt" 2> /dev/null)" == "done" ]] || problem="${problem} slow.txt is $(cat "${dir}/slow.txt" 2> /dev/null)"
  row "Cancellation" "build again after SIG${sig}" "the finished action is reused, the cancelled one runs" \
    "exit ${RC}, ran $(ran "${dir}")" "${problem}"
}

# faulted FAULT DIR: build in DIR with a fault set. Leaves the status in RC.
faulted() {
  RC=0
  BB_FAULT="$1" "${BB}" build -C "$2" > "$2/.out" 2> "$2/.err" || RC=$?
}

test_recovery() {
  local clean="${ROOT}/clean" point action dir problem first
  for point in ${POINTS}; do
    for action in ${ACTIONS}; do
      dir="$(fresh "kill-${point}-${action}")"
      # The shell reports a killed command on its own stderr.
      faulted "${point}:${action}" "${dir}" 2> /dev/null
      first="${RC}"
      problem=""
      [[ "${first}" -eq 137 ]] || problem="the build was not killed: exit ${first}"
      bb "${dir}"
      [[ "${RC}" -eq 0 ]] || problem="${problem} the next build exited ${RC}"
      [[ -z "$(same_outputs "${dir}" "${clean}")" ]] || problem="${problem} $(same_outputs "${dir}" "${clean}")"
      [[ -z "$(expected "${dir}")" ]] || problem="${problem} $(expected "${dir}")"
      [[ "$(leftovers "${dir}")" -eq 0 ]] || problem="${problem} the killed build's staging directory was left"
      row "Recovery" "kill at ${point} of ${action}, then build" "a correct build" "killed with ${first}, then ran $(ran "${dir}")" "${problem}"
    done
  done

  # Control: a fault that names no action kills nothing.
  dir="$(fresh kill-control)"
  faulted "mid-blob:nothing" "${dir}"
  problem=""
  [[ "${RC}" -eq 0 ]] || problem="exit ${RC}"
  row "Recovery" "control: a fault for an action that does not exist" "the build finishes" "exit ${RC}" "${problem}"
}

test_failures() {
  local dir problem
  dir="$(fresh fail-compile)"
  printf 'this is not C\n' >> "${dir}/main.c"
  bb "${dir}"
  problem=""
  [[ "${RC}" -eq 1 ]] || problem="exit ${RC}"
  grep -q '^failed object: exit' "${dir}/.out" || problem="${problem} no failed line"
  [[ -s "${dir}/.err" ]] || problem="${problem} the compiler's message was not shown"
  [[ ! -e "${dir}/obj/main.o" && ! -e "${dir}/bin/hello" ]] || problem="${problem} an output of the failed action exists"
  [[ "$(leftovers "${dir}")" -eq 0 ]] || problem="${problem} a staging directory was left"
  row "Failure" "a compile error" "exit 1, the message shown, no output, the generator's result kept" \
    "exit ${RC}, ran $(ran "${dir}")" "${problem}"

  cp "${REPO}/fixtures/hello/main.c" "${dir}/main.c"
  bb "${dir}"
  problem="$(expected "${dir}")"
  [[ "$(ran "${dir}")" == "hello,object" ]] || problem="${problem} ran $(ran "${dir}")"
  row "Failure" "fix the error and build again" "the compile and the link run" "exit ${RC}, ran $(ran "${dir}")" "${problem}"

  dir="$(fresh fail-missing)"
  rm "${dir}/main.c"
  bb "${dir}"
  problem=""
  [[ "${RC}" -eq 1 ]] || problem="exit ${RC}"
  grep -q 'the input main.c is missing' "${dir}/.err" || problem="${problem} the missing input was not named"
  row "Failure" "an input is missing" "exit 1, the input named" "exit ${RC}, ran $(ran "${dir}")" "${problem}"

  dir="$(fresh fail-manifest)"
  printf 'not a manifest' > "${dir}/bb.json"
  bb "${dir}"
  problem=""
  [[ "${RC}" -eq 2 ]] || problem="exit ${RC}"
  row "Failure" "a manifest that is not one" "exit 2" "exit ${RC}" "${problem}"

  dir="$(fresh fail-tool)"
  sed -i.bak 's/"tool": "sh"/"tool": "no-such-tool-anywhere"/' "${dir}/bb.json" && rm -f "${dir}/bb.json.bak"
  bb "${dir}"
  problem=""
  [[ "${RC}" -eq 2 ]] || problem="exit ${RC}"
  grep -q 'no-such-tool-anywhere' "${dir}/.err" || problem="${problem} the tool was not named"
  row "Failure" "a tool the host does not have" "exit 2, the tool named" "exit ${RC}" "${problem}"

  dir="$(fresh fail-option)"
  bb "${dir}" --no-such-option
  problem=""
  [[ "${RC}" -eq 2 ]] || problem="exit ${RC}"
  row "Failure" "an unknown option" "exit 2" "exit ${RC}" "${problem}"

  dir="$(fresh fail-memory)"
  sed -i.bak 's/"name": "object",/"name": "object", "memory_mb": 100,/' "${dir}/bb.json" && rm -f "${dir}/bb.json.bak"
  bb "${dir}" --memory-mb 50
  problem=""
  [[ "${RC}" -eq 1 ]] || problem="exit ${RC}"
  grep -q '^failed object: it reserves' "${dir}/.out" || problem="${problem} the reservation was not refused"
  row "Failure" "an action that reserves more memory than the build may use" "exit 1, refused before it starts" "exit ${RC}" "${problem}"
  bb "${dir}" --memory-mb 100
  problem=""
  [[ "${RC}" -eq 0 ]] || problem="exit ${RC}"
  row "Failure" "the same action with enough memory allowed" "exit 0" "exit ${RC}" "${problem}"
}

# Four actions that sleep and need nothing from each other.
test_parallel() {
  local dir="${ROOT}/parallel" problem="" i start end took
  rm -rf "${dir}"
  mkdir -p "${dir}"
  {
    printf '{"version": 1, "actions": [\n'
    for i in 1 2 3 4; do
      printf '  {"name": "nap%s", "tool": "sh", "args": ["-c", "sleep 1; printf %s > nap%s.txt"], "inputs": [], "output": "nap%s.txt"}' "${i}" "${i}" "${i}" "${i}"
      [[ "${i}" -lt 4 ]] && printf ','
      printf '\n'
    done
    printf ']}\n'
  } > "${dir}/bb.json"
  start="$(date +%s)"
  bb "${dir}" --jobs 4
  end="$(date +%s)"
  took=$((end - start))
  [[ "${RC}" -eq 0 ]] || problem="exit ${RC}"
  [[ "${took}" -le 3 ]] || problem="${problem} four one-second actions took ${took} s with four CPUs"
  row "Scheduling" "four independent one-second actions, --jobs 4" "they run together: 3 s or less" "exit ${RC}, ${took} s" "${problem}"

  rm -rf "${dir}/.bb" "${dir}"/nap*.txt
  start="$(date +%s)"
  bb "${dir}" --jobs 1
  end="$(date +%s)"
  took=$((end - start))
  problem=""
  [[ "${RC}" -eq 0 ]] || problem="exit ${RC}"
  [[ "${took}" -ge 4 ]] || problem="${problem} four one-second actions took ${took} s with one CPU"
  row "Scheduling" "the same actions, --jobs 1" "one at a time: 4 s or more" "exit ${RC}, ${took} s" "${problem}"
}

main() {
  if (( $# != 3 )); then
    err "usage: run.sh BB REPO WORK"
    exit 2
  fi
  BB="$1"
  REPO="$2"
  local work="$3" tool
  for tool in cc sh cmp find sort pgrep sleep; do
    if ! command -v "${tool}" > /dev/null; then
      err "run.sh: ${tool} is not on PATH"
      exit 2
    fi
  done
  if [[ ! -x "${BB}" ]]; then
    err "run.sh: ${BB} is not an executable"
    exit 2
  fi
  case "${work}" in
    /*) ;;
    *)
      err "run.sh: WORK must be an absolute path"
      exit 2
      ;;
  esac

  ROOT="${work}/state"
  ROWS="${work}/m1.tsv"
  rm -rf "${ROOT}" "${ROWS}"
  mkdir -p "${ROOT}"
  printf 'test\tcheck\texpected\tobserved\tverdict\n' > "${ROWS}"

  test_build
  test_parity
  test_noop
  test_relocation
  cancel_with INT
  cancel_with TERM
  test_recovery
  test_failures
  test_parallel

  printf 'm1 exit tests: %s rows, %s mismatches (%s)\n' "${N}" "${BAD}" "${ROWS}"
  grep MISMATCH "${ROWS}" | sed 's/^/   /' || true
  if [[ "${BAD}" -ne 0 ]]; then
    printf 'RESULT M1 FAIL\n'
    exit 1
  fi
  printf 'RESULT M1 PASS\n'
}

main "$@"
