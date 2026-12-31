#!/usr/bin/env bash
#
# INV-0003: build the three-action oracle.
#
# Check, test and lint the in-memory evaluator in oracle/, then build its
# trace program and run it. The program prints one row per edit and action
# order, and exits non-zero if any row differs from its expectation or from
# a clean evaluation. A planted failing test must fail, so a pass means the
# tests ran.
#
# Usage: run.sh
#   SPIKE_WORK=DIR  reuse the checkout and seed from INV-0001 in DIR
#
# Needs git, curl, jq, sha256sum, awk and clang (16 or newer) on PATH.
# Prints one line: RESULT INV-0003 PASS|FAIL|BLOCKED

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=spikes/lib.sh
source "${HERE}/../lib.sh"

main() {
  if ! need git curl jq sha256sum awk clang; then
    result INV-0003 BLOCKED "a required tool is missing"
    return 0
  fi

  local work logs src seed trial
  work="$(work_dir)"
  logs="${work}/logs/inv-0003"
  src="${work}/blood-upstream"
  seed="${work}/seed"
  trial="${work}/trial/inv-0003"
  rm -rf "${logs}" "${trial}"
  mkdir -p "${logs}" "${trial}"
  printf 'work: %s\n' "${work}"

  upstream_checkout "${src}"
  seed_install "${src}" "${seed}" > /dev/null
  export PATH="${seed}/bin:${PATH}"
  export BLOOD_CACHE_DIR="${work}/cache/inv-0003"
  rm -rf "${BLOOD_CACHE_DIR}"

  cp -R "${HERE}/oracle" "${trial}/oracle"
  cd "${trial}/oracle"

  local failed=""
  step "${logs}" check blood check || failed="${failed} check"
  step "${logs}" test blood test || failed="${failed} test"
  step "${logs}" lint blood lint || failed="${failed} lint"
  step "${logs}" build blood build oracle.main -o "${trial}/oracle-trace" || failed="${failed} build"
  if [[ -x "${trial}/oracle-trace" ]]; then
    if "${trial}/oracle-trace" > "${logs}/trace.tsv"; then
      printf '== trace: %s rows, all ok\n' "$(($(wc -l < "${logs}/trace.tsv") - 1))"
    else
      failed="${failed} trace"
    fi
    if grep -q MISMATCH "${logs}/trace.tsv"; then
      failed="${failed} trace-mismatch"
    fi
  fi

  # Negative control: a planted false assertion must fail the run.
  cat >> matrix_tests.blood << 'EOF'

test "planted failure" { assert normalize("A") == "B" }
EOF
  if step "${logs}" control blood test; then
    failed="${failed} control-did-not-fail"
  elif ! grep -q 'failed=1' "${logs}/control.log"; then
    failed="${failed} control-wrong-failure"
  fi

  printf '\nstep\texit\tseconds\n'
  cat "${logs}/steps.tsv"
  printf 'logs: %s\n' "${logs}"

  if [[ -n "${failed}" ]]; then
    result INV-0003 FAIL "failed steps:${failed}"
    return 1
  fi
  result INV-0003 PASS
}

main "$@"
