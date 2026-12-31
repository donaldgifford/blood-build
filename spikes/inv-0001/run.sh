#!/usr/bin/env bash
#
# INV-0001: reproduce the compiler toolchain.
#
# Clone upstream Blood at the pin, install the seed compiler its seed.json
# names after checking the SHA-256, then check and test pkg/core, build the
# compiler with the seed, and check pkg/core with the compiler just built.
#
# Usage: run.sh
#   SPIKE_WORK=DIR  keep the checkout, seed, store and logs in DIR
#
# Needs git, curl, jq, sha256sum, awk and clang (16 or newer) on PATH.
# Prints one line: RESULT INV-0001 PASS|FAIL|BLOCKED

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=spikes/lib.sh
source "${HERE}/../lib.sh"

main() {
  if ! need git curl jq sha256sum awk clang; then
    result INV-0001 BLOCKED "a required tool is missing"
    return 0
  fi

  local work logs src seed
  work="$(work_dir)"
  logs="${work}/logs/inv-0001"
  src="${work}/blood-upstream"
  seed="${work}/seed"
  rm -rf "${logs}"
  mkdir -p "${logs}"
  printf 'work: %s\n' "${work}"

  upstream_checkout "${src}"
  local seed_info
  seed_info="$(seed_install "${src}" "${seed}")"

  # The seed first on PATH, and a cache of its own so nothing is warm.
  export PATH="${seed}/bin:${PATH}"
  export BLOOD_CACHE_DIR="${work}/cache/inv-0001"
  rm -rf "${BLOOD_CACHE_DIR}" "${work}/blood-new"

  {
    printf 'date: %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    printf 'host: %s\n' "$(uname -srmo)"
    printf 'upstream: %s\n' "$(git -C "${src}" rev-parse HEAD)"
    printf 'seed: %s\n' "${seed_info}"
    printf 'seed version: %s\n' "$(blood --version)"
    printf 'clang: %s\n' "$(clang --version | head -n 1)"
  } | tee "${logs}/toolchain.txt"

  cd "${src}"
  local failed=""
  step "${logs}" load blood load --stage-only . || failed="${failed} load"
  step "${logs}" seed-check-core blood check pkg/core/ || failed="${failed} seed-check-core"
  step "${logs}" seed-test-core blood test pkg/core/ || failed="${failed} seed-test-core"
  step "${logs}" build blood build --dev blood.drive.main -o "${work}/blood-new" \
    || failed="${failed} build"
  if [[ -x "${work}/blood-new" ]]; then
    step "${logs}" new-version "${work}/blood-new" --version || failed="${failed} new-version"
    step "${logs}" new-check-core "${work}/blood-new" check pkg/core/ \
      || failed="${failed} new-check-core"
    # The same build again with the store warm, to separate first-load cost.
    step "${logs}" rebuild blood build --dev blood.drive.main -o "${work}/blood-new-2" \
      || failed="${failed} rebuild"
  fi

  printf '\nstep\texit\tseconds\n'
  cat "${logs}/steps.tsv"
  printf 'logs: %s\n' "${logs}"

  if [[ -n "${failed}" ]]; then
    result INV-0001 FAIL "failed steps:${failed}"
    return 1
  fi
  result INV-0001 PASS
}

main "$@"
