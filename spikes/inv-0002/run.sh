#!/usr/bin/env bash
#
# INV-0002: consume blood_core outside the compiler.
#
# Copy pkg/core from the pinned upstream checkout into a fresh workspace with
# no compiler member, then load, check and test it there with a fresh store.
# Add the consumer package in consumer/ and run its tests. A planted failing
# test must fail, so a pass means the tests ran.
#
# Usage: run.sh
#   SPIKE_WORK=DIR  reuse the checkout and seed from INV-0001 in DIR
#
# Needs git, curl, jq, sha256sum, awk and clang (16 or newer) on PATH.
# Prints one line: RESULT INV-0002 PASS|FAIL|BLOCKED

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=spikes/lib.sh
source "${HERE}/../lib.sh"

main() {
  if ! need git curl jq sha256sum awk clang; then
    result INV-0002 BLOCKED "a required tool is missing"
    return 0
  fi

  local work logs src seed trial
  work="$(work_dir)"
  logs="${work}/logs/inv-0002"
  src="${work}/blood-upstream"
  seed="${work}/seed"
  trial="${work}/trial/inv-0002"
  rm -rf "${logs}" "${trial}"
  mkdir -p "${logs}" "${trial}/pkg"
  printf 'work: %s\n' "${work}"

  upstream_checkout "${src}"
  seed_install "${src}" "${seed}" > /dev/null
  export PATH="${seed}/bin:${PATH}"
  export BLOOD_CACHE_DIR="${work}/cache/inv-0002"
  rm -rf "${BLOOD_CACHE_DIR}"

  cp -R "${src}/pkg/core" "${trial}/pkg/core"
  cp "${src}/LICENSE" "${trial}/LICENSE"
  cd "${trial}"

  local failed=""

  # 1. The package alone.
  printf '%s\n' 'Workspace { members: ["pkg/core"] }' > workspace.blood
  step "${logs}" alone-load blood load --stage-only . || failed="${failed} alone-load"
  step "${logs}" alone-check blood check pkg/core/ || failed="${failed} alone-check"
  step "${logs}" alone-test blood test pkg/core/ || failed="${failed} alone-test"

  # What the package reaches outside itself: every dotted name whose first
  # segment is not one of its own.
  # Test files and comments are left out.
  grep -hv '^ *//' pkg/core/*.blood --exclude='*_tests.blood' \
    | grep -oE '\b(std|bind)(\.[A-Za-z_][A-Za-z0-9_]*)+' \
    | sort | uniq -c | sort -rn > "${logs}/closure.txt" || true
  printf 'closure: %s distinct std and bind names\n' "$(wc -l < "${logs}/closure.txt")"

  # 2. A second package that imports only the public types.
  cp -R "${HERE}/consumer" pkg/bbprobe
  printf '%s\n' 'Workspace { members: ["pkg/core", "pkg/bbprobe"] }' > workspace.blood
  step "${logs}" consumer-check blood check pkg/bbprobe/ || failed="${failed} consumer-check"
  step "${logs}" consumer-test blood test pkg/bbprobe/ || failed="${failed} consumer-test"
  step "${logs}" consumer-lint blood lint pkg/bbprobe/ || failed="${failed} consumer-lint"

  # 3. Negative control: a planted false assertion must fail the run.
  cat >> pkg/bbprobe/action_tests.blood << 'EOF'

test "planted failure" { assert blood_core.input_digest(b"A") == blood_core.input_digest(b"B") }
EOF
  if step "${logs}" control blood test pkg/bbprobe/; then
    failed="${failed} control-did-not-fail"
  elif ! grep -q 'failed=1' "${logs}/control.log"; then
    failed="${failed} control-wrong-failure"
  fi

  printf '\nstep\texit\tseconds\n'
  cat "${logs}/steps.tsv"
  printf 'logs: %s\n' "${logs}"

  if [[ -n "${failed}" ]]; then
    result INV-0002 FAIL "failed steps:${failed}"
    return 1
  fi
  result INV-0002 PASS
}

main "$@"
