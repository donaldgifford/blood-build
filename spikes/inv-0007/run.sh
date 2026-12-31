#!/usr/bin/env bash
#
# INV-0007: replay a bounded Bazel action graph.
#
# Build the fixture in fixture/ with a pinned Bazel in a disposable workspace
# and keep its action export and outputs as the reference. Then build the
# replayer from replay/, the store of INV-0004 and the runner of INV-0005, and
# replay the export in independent execution roots.
#
# Usage: run.sh
#   SPIKE_WORK=DIR  reuse the checkout and seed from INV-0001 in DIR
#   BAZEL=PATH      the bazel or bazelisk to use
#
# Needs git, curl, jq, sha256sum, awk, cmp, python3, bash and clang (16 or
# newer) on PATH, and bazel or bazelisk. Replays only the export it has just
# made from its own fixture.
# Prints one line: RESULT INV-0007 PASS|FAIL|BLOCKED

set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=spikes/lib.sh
source "${HERE}/../lib.sh"

readonly BIN_DIR="bazel-out/k8-fastbuild/bin"

BIN=""
EVIDENCE=""
ROOT=""
ROWS=""
FAILED=""
N=0
RC=0

# row STEP EXPECTED OBSERVED PROBLEM
row() {
  local verdict="ok"
  if [[ -n "$4" ]]; then
    verdict="MISMATCH: $4"
    FAILED="${FAILED} $1"
  fi
  N=$((N + 1))
  printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "${verdict}" >> "${ROWS}"
}

# replay NAME EXPORT INPUTS STATE: run the replayer in a fresh process, with
# outputs in a new directory. Sets RC. The report is ROOT/NAME.report.
replay() {
  rm -rf "${ROOT}/$1.out"
  RC=0
  "${BIN}" "$2" "$3" "$4" "${ROOT}/$1.out" > "${ROOT}/$1.report" 2> "${ROOT}/$1.stderr" || RC=$?
}

counts() { awk -F'\t' '$1 == "counts" { print $3, $4, $5, $6 }' "${ROOT}/$1.report"; }

# same NAME: the replayed outputs equal Bazel's, byte for byte. Prints a problem or nothing.
same() {
  local f
  for f in hello.txt shout.txt; do
    if ! cmp -s "${ROOT}/$1.out/${BIN_DIR}/${f}" "${EVIDENCE}/expected/${f}"; then
      printf '%s differs from the Bazel output' "${f}"
      return
    fi
  done
}

find_bazel() {
  local found="${BAZEL:-}" candidate
  if [[ -z "${found}" ]]; then found="$(type -P bazel || true)"; fi
  if [[ -z "${found}" ]]; then
    for candidate in "${HOME}"/.local/share/mise/installs/bazelisk/*/bazelisk; do
      [[ -x "${candidate}" ]] && found="${candidate}"
    done
  fi
  printf '%s\n' "${found}"
}

main() {
  if ! need git curl jq sha256sum awk cmp python3 bash clang; then
    result INV-0007 BLOCKED "a required tool is missing"
    return 0
  fi
  local bazel
  bazel="$(find_bazel)"
  if [[ -z "${bazel}" ]]; then
    result INV-0007 BLOCKED "neither bazel nor bazelisk was found"
    return 0
  fi

  local work logs src seed trial shell ws base problem p
  work="$(work_dir)"
  logs="${work}/logs/inv-0007"
  src="${work}/blood-upstream"
  seed="${work}/seed"
  trial="${work}/trial/inv-0007"
  if [[ -d "${trial}" ]]; then chmod -R u+w "${trial}" 2> /dev/null; fi
  rm -rf "${logs}" "${trial}"
  mkdir -p "${logs}" "${trial}"
  printf 'work: %s\n' "${work}"
  EVIDENCE="${logs}/evidence"
  ROOT="${trial}/replays"
  ROWS="${logs}/replay.tsv"
  ws="${trial}/ws"
  base="${trial}/bazel-root"
  mkdir -p "${EVIDENCE}/expected" "${EVIDENCE}/inputs" "${ROOT}"
  printf 'step\texpected\tobserved\tverdict\n' > "${ROWS}"

  # 1. The reference, before any replay. NixOS has no /bin/bash, so the shell
  # is given to Bazel by hand. It is the first manually supplied input.
  shell="$(readlink -f "$(type -P bash)")"
  cp -R "${HERE}/fixture" "${ws}"
  (
    cd "${ws}" || exit 1
    "${bazel}" --version > "${EVIDENCE}/version.txt" 2> "${logs}/bazel.log" || exit 1
    "${bazel}" --output_user_root="${base}" build --shell_executable="${shell}" //... >> "${logs}/bazel.log" 2>&1 || exit 1
    "${bazel}" --output_user_root="${base}" aquery --shell_executable="${shell}" 'deps(//...)' --output=jsonproto \
      > "${EVIDENCE}/actions.json" 2>> "${logs}/bazel.log" || exit 1
    cp bazel-bin/hello.txt bazel-bin/shout.txt bazel-bin/tagged.txt bazel-bin/written.txt "${EVIDENCE}/expected/" || exit 1
    "${bazel}" --output_user_root="${base}" info execution_root > "${trial}/execution_root" 2>> "${logs}/bazel.log" || exit 1
  )
  local reference=$?
  problem=""
  [[ "${reference}" -eq 0 ]] || problem="the Bazel reference build failed: $(tail -n 3 "${logs}/bazel.log" | tr '\n' ' ')"
  printf 'hello\n' | cmp -s - "${EVIDENCE}/expected/hello.txt" || problem="${problem} Bazel did not write hello"
  row "Bazel reference build" "hello.txt holds hello" "$(cat "${EVIDENCE}/version.txt" 2> /dev/null), $(jq '.actions | length' "${EVIDENCE}/actions.json" 2> /dev/null) actions exported" "${problem}"

  # 2. The supplemental closure: every path an action reads and none writes,
  # copied by hand from Bazel's execution root.
  local exec_root
  exec_root="$(cat "${trial}/execution_root" 2> /dev/null)"
  printf 'path\tsha256\torigin\n' > "${EVIDENCE}/inputs.tsv"
  python3 -I "${HERE}/closure.py" "${EVIDENCE}/actions.json" > "${trial}/closure.txt" 2> /dev/null
  while IFS= read -r p; do
    mkdir -p "${EVIDENCE}/inputs/$(dirname "${p}")"
    cp -L "${exec_root}/${p}" "${EVIDENCE}/inputs/${p}" 2> /dev/null || FAILED="${FAILED} closure:${p}"
    printf '%s\t%s\tcopied by hand from the Bazel execution root\n' "${p}" \
      "$(sha256sum "${EVIDENCE}/inputs/${p}" 2> /dev/null | cut -d' ' -f1)" >> "${EVIDENCE}/inputs.tsv"
  done < "${trial}/closure.txt"
  printf '%s\t%s\tnot copied: named by absolute path in every action, given to Bazel with --shell_executable\n' \
    "${shell}" "$(sha256sum "${shell}" | cut -d' ' -f1)" >> "${EVIDENCE}/inputs.tsv"

  # The Bazel server this script started is no longer needed.
  (cd "${ws}" && "${bazel}" --output_user_root="${base}" shutdown >> "${logs}/bazel.log" 2>&1) || true

  # 3. The replayer: its own files plus the store and the runner.
  upstream_checkout "${src}" || { result INV-0007 BLOCKED "no upstream checkout"; return 0; }
  seed_install "${src}" "${seed}" > /dev/null || { result INV-0007 BLOCKED "no seed compiler"; return 0; }
  local hostpath="${PATH}"
  export PATH="${seed}/bin:${PATH}"
  export BLOOD_CACHE_DIR="${work}/cache/inv-0007"
  rm -rf "${BLOOD_CACHE_DIR}"
  cp -R "${HERE}/replay" "${trial}/replay"
  cp "${HERE}/../inv-0004/pstore/store.blood" "${HERE}/../inv-0005/runner/job.blood" "${trial}/replay/"
  BIN="${trial}/replay-bin"
  (
    cd "${trial}/replay" || exit 1
    rc=0
    step "${logs}" check blood check || rc=1
    step "${logs}" lint blood lint || true
    step "${logs}" build blood build replay.main -o "${BIN}" || rc=1
    exit "${rc}"
  ) || FAILED="${FAILED} compile"
  export PATH="${hostpath}"
  if [[ ! -x "${BIN}" ]]; then
    result INV-0007 FAIL "the replayer did not build"
    return 1
  fi

  # 4. Replay into an empty store. Nothing of Bazel's outputs is in reach.
  replay first "${EVIDENCE}/actions.json" "${EVIDENCE}/inputs" "${ROOT}/state"
  problem="$(same first)"
  [[ "${RC}" -eq 0 && "$(counts first)" == "executed=2 hits=0 unsupported=2 failed=0" ]] || problem="${problem} exit ${RC}, $(counts first)"
  row "Replay into an empty store" "2 executed, 2 unsupported, outputs identical" "$(counts first)" "${problem}"
  cp "${ROOT}/first.report" "${EVIDENCE}/replay.report"

  # The unsupported actions are named with a reason.
  problem=""
  grep -q $'^action\t//:tagged\tGenrule\tunsupported\texecution requirement no-cache is not supported\t' "${ROOT}/first.report" \
    || problem="//:tagged was not refused for its execution requirement"
  grep -q $'^action\t//:written\tFileWrite\tunsupported\tmnemonic FileWrite is not in the supported set' "${ROOT}/first.report" \
    || problem="${problem} //:written was not refused for its mnemonic"
  [[ ! -e "${ROOT}/first.out/${BIN_DIR}/tagged.txt" && ! -e "${ROOT}/first.out/${BIN_DIR}/written.txt" ]] || problem="${problem} an unsupported action produced an output"
  row "Unsupported actions" "each named with its label, mnemonic, key and reason; no output" \
    "$(awk -F'\t' '$4 == "unsupported" { printf "%s: %s; ", $2, $5 }' "${ROOT}/first.report")" "${problem}"

  # 5. Restart with the store kept.
  replay restart "${EVIDENCE}/actions.json" "${EVIDENCE}/inputs" "${ROOT}/state"
  problem="$(same restart)"
  [[ "${RC}" -eq 0 && "$(counts restart)" == "executed=0 hits=2 unsupported=2 failed=0" ]] || problem="${problem} exit ${RC}, $(counts restart)"
  row "Repeat after restart, store kept" "0 executed, 2 hits, outputs identical" "$(counts restart)" "${problem}"

  # 6. Restart with an empty store.
  replay again "${EVIDENCE}/actions.json" "${EVIDENCE}/inputs" "${ROOT}/state-again"
  problem="$(same again)"
  [[ "${RC}" -eq 0 && "$(counts again)" == "executed=2 hits=0 unsupported=2 failed=0" ]] || problem="${problem} exit ${RC}, $(counts again)"
  [[ "$(grep '^output' "${ROOT}/again.report")" == "$(grep '^output' "${ROOT}/first.report")" ]] || problem="${problem} output digests changed between runs"
  row "Repeat with an empty store" "2 executed, same digests, outputs identical" "$(counts again)" "${problem}"

  # 7. Remove one required tool. The export is rewritten to name a shell in a
  # directory this script owns, so that the shell can be taken away.
  mkdir -p "${trial}/tools"
  ln -s "${shell}" "${trial}/tools/bash"
  jq --arg from "${shell}" --arg to "${trial}/tools/bash" \
    '.actions |= map(if .arguments then .arguments |= map(if . == $from then $to else . end) else . end)' \
    "${EVIDENCE}/actions.json" > "${trial}/moved.json"
  replay moved "${trial}/moved.json" "${EVIDENCE}/inputs" "${ROOT}/state-moved"
  problem="$(same moved)"
  [[ "${RC}" -eq 0 && "$(counts moved)" == "executed=2 hits=0 unsupported=2 failed=0" ]] || problem="${problem} exit ${RC}, $(counts moved)"
  row "Replay with the shell at another path" "2 executed, outputs identical" "$(counts moved)" "${problem}"

  rm "${trial}/tools/bash"
  replay removed "${trial}/moved.json" "${EVIDENCE}/inputs" "${ROOT}/state-removed"
  problem=""
  [[ "${RC}" -eq 3 ]] || problem="exit ${RC}, expected 3"
  grep -q $'\tfailed\tcannot start: ' "${ROOT}/removed.report" || problem="${problem} the failure did not name the tool"
  [[ ! -e "${ROOT}/removed.out/${BIN_DIR}/hello.txt" ]] || problem="${problem} an output appeared without the tool"
  row "Remove the shell, fresh store" "explicit failure, no output" \
    "exit ${RC}; $(awk -F'\t' '$4 == "failed" { print $5; exit }' "${ROOT}/removed.report" | sed "s|${trial}|TRIAL|g")" "${problem}"

  replay removed-warm "${trial}/moved.json" "${EVIDENCE}/inputs" "${ROOT}/state-moved"
  row "Remove the shell, warm store" "recorded, not required" "exit ${RC}; $(counts removed-warm)" ""

  # 8. An input that was not supplied.
  mkdir -p "${trial}/no-inputs"
  replay unknown "${EVIDENCE}/actions.json" "${trial}/no-inputs" "${ROOT}/state-unknown"
  problem=""
  grep -q $'\tunsupported\tinput external/bazel_tools/tools/genrule/genrule-setup.sh is not in the supplied closure\t' "${ROOT}/unknown.report" \
    || problem="the missing input was not named"
  [[ "$(counts unknown)" == "executed=0 hits=0 unsupported=4 failed=0" ]] || problem="${problem} $(counts unknown)"
  row "Withhold the supplemental inputs" "every action refused, the input named" "$(counts unknown)" "${problem}"

  # 9. An export that is not JSON.
  printf 'not json' > "${trial}/bad.json"
  replay bad "${trial}/bad.json" "${EVIDENCE}/inputs" "${ROOT}/state-bad"
  problem=""
  [[ "${RC}" -eq 2 ]] || problem="exit ${RC}, expected 2"
  row "An export that is not JSON" "exit 2" "exit ${RC}; $(head -n 1 "${ROOT}/bad.stderr")" "${problem}"

  # 10. Control: the byte comparison notices a wrong output.
  printf 'HELLO\n' > "${ROOT}/first.out/${BIN_DIR}/hello.txt"
  problem=""
  [[ -n "$(same first)" ]] || problem="the comparison accepted a wrong output"
  row "Control: overwrite a replayed output" "the comparison reports it" "$(same first)" "${problem}"

  jq -c '.actions[] | {mnemonic, arguments, environmentVariables, executionInfo}' "${EVIDENCE}/actions.json" > "${EVIDENCE}/spawns.jsonl"
  chmod -R u+w "${trial}/bazel-root" 2> /dev/null || true

  printf '== replay: %s rows, %s mismatches\n' "${N}" "$(grep -c MISMATCH "${ROWS}" || true)"
  grep MISMATCH "${ROWS}" | sed 's/^/   /' || true
  printf 'logs: %s\n' "${logs}"

  if [[ -n "${FAILED}" ]]; then
    result INV-0007 FAIL "failed:${FAILED}"
    return 1
  fi
  result INV-0007 PASS
}

main "$@"
