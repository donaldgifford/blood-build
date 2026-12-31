#!/usr/bin/env bash
#
# INV-0006: measure graph and scheduler scaling.
#
# Build the probe in scale/ and run it once per sample: one process builds
# one graph with one worker count. Rows go to raw.tsv. summarize.py reduces
# them and applies the acceptance checks.
#
# Usage: run.sh
#   SPIKE_WORK=DIR  reuse the checkout and seed from INV-0001 in DIR
#   TRIALS=N        samples per cell of the main grid (default 5)
#
# Needs git, curl, jq, sha256sum, awk, python3, nproc, timeout and clang (16
# or newer) on PATH.
# Prints one line: RESULT INV-0006 PASS|FAIL|BLOCKED

set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=spikes/lib.sh
source "${HERE}/../lib.sh"

readonly FAMILIES="chain tree diamond fanout"
readonly SIZES="1000 10000 100000 1000000"
readonly TEN_MILLION=10000000
# The ten million node runs must fit this address space, in kilobytes.
readonly BUDGET_KB=8388608
readonly GUARD=300
readonly WORK=2000

BIN=""
RAW=""
SKIPS=""
FAILED=""

# sample FAMILY NODES WORKERS WORK MODE [PROGRAM]: one process, one row.
sample() {
  local rc=0
  BLOOD_THREADS="$3" timeout "${GUARD}" "${BIN}" "$@" >> "${RAW}" 2>> "${RAW}.stderr" || rc=$?
  if [[ "${rc}" -ne 0 ]]; then
    FAILED="${FAILED} $1/$2/w$3/$5:exit${rc}"
  fi
}

main() {
  if ! need git curl jq sha256sum awk python3 nproc timeout clang; then
    result INV-0006 BLOCKED "a required tool is missing"
    return 0
  fi

  local work logs src seed trial cpus trials family n w mode
  work="$(work_dir)"
  logs="${work}/logs/inv-0006"
  src="${work}/blood-upstream"
  seed="${work}/seed"
  trial="${work}/trial/inv-0006"
  trials="${TRIALS:-5}"
  cpus="$(nproc)"
  rm -rf "${logs}" "${trial}"
  mkdir -p "${logs}" "${trial}"
  printf 'work: %s\n' "${work}"

  upstream_checkout "${src}" || { result INV-0006 BLOCKED "no upstream checkout"; return 0; }
  seed_install "${src}" "${seed}" > /dev/null || { result INV-0006 BLOCKED "no seed compiler"; return 0; }
  local hostpath="${PATH}"
  export PATH="${seed}/bin:${PATH}"
  export BLOOD_CACHE_DIR="${work}/cache/inv-0006"
  rm -rf "${BLOOD_CACHE_DIR}"

  cp -R "${HERE}/scale" "${trial}/scale"
  BIN="${trial}/scale-bin"
  RAW="${logs}/raw.tsv"
  SKIPS="${logs}/skips.txt"
  : > "${SKIPS}"
  (
    cd "${trial}/scale" || exit 1
    rc=0
    step "${logs}" check blood check || rc=1
    step "${logs}" lint blood lint || true
    step "${logs}" build blood build scale.main -o "${BIN}" || rc=1
    exit "${rc}"
  ) || FAILED="${FAILED} compile"
  export PATH="${hostpath}"
  if [[ ! -x "${BIN}" ]]; then
    result INV-0006 FAIL "the probe did not build"
    return 1
  fi

  local counts="1 2 4"
  [[ "${cpus}" -gt 4 ]] && counts="${counts} ${cpus}"
  {
    printf 'cpus\t%s\n' "${cpus}"
    printf 'worker counts\t%s\n' "${counts}"
    printf 'trials\t%s\n' "${trials}"
    printf 'work rounds\t%s\n' "${WORK}"
    printf 'ten million budget kB\t%s\n' "${BUDGET_KB}"
    printf 'generator\t%s\n' "$(sha256sum "${HERE}/scale/graph.blood" | cut -d' ' -f1)"
    printf 'seed\tnone: the family and the node count fix the graph\n'
    printf 'kernel\t%s\n' "$(uname -sr)"
    printf 'cpu\t%s\n' "$(awk -F': ' '/model name/ { print $2; exit }' /proc/cpuinfo)"
    printf 'governor\t%s\n' "$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2> /dev/null || echo unknown)"
    printf 'memory kB\t%s\n' "$(awk '/MemTotal/ { print $2 }' /proc/meminfo)"
  } > "${logs}/conditions.txt"

  "${BIN}" header > "${RAW}"

  # Warm up: three untimed runs.
  for _ in 1 2 3; do "${BIN}" diamond 100000 "${cpus}" 0 plain > /dev/null 2>&1 || true; done

  printf '== grid: no simulated cost\n'
  for _ in $(seq 1 "${trials}"); do
    for n in ${SIZES}; do
      for family in ${FAMILIES}; do
        for w in ${counts}; do sample "${family}" "${n}" "${w}" 0 plain; done
      done
    done
  done

  printf '== grid: %s rounds of simulated cost per node\n' "${WORK}"
  for _ in $(seq 1 "${trials}"); do
    for n in 1000 10000 100000; do
      for family in ${FAMILIES}; do
        for w in ${counts}; do sample "${family}" "${n}" "${w}" "${WORK}" plain; done
      done
    done
  done

  printf '== memory per node\n'
  for family in ${FAMILIES}; do
    for n in 100000 1000000; do sample "${family}" "${n}" 1 0 lean; done
  done

  printf '== ten million nodes within %s kB\n' "${BUDGET_KB}"
  for family in ${FAMILIES}; do
    for mode in lean plain; do
      for w in 1 "${cpus}"; do
        if ! (ulimit -v "${BUDGET_KB}" && BLOOD_THREADS="${w}" timeout "${GUARD}" "${BIN}" "${family}" "${TEN_MILLION}" "${w}" 0 "${mode}" >> "${RAW}" 2>> "${RAW}.stderr"); then
          printf '%s\t%s\tw%s\t%s\tdid not finish within the budget\n' "${family}" "${TEN_MILLION}" "${w}" "${mode}" >> "${SKIPS}"
        fi
      done
    done
  done

  printf '== simulated cpu and memory costs\n'
  for family in ${FAMILIES}; do
    for w in ${counts}; do sample "${family}" 100000 "${w}" 200 costs; done
  done

  printf '== failure, oversized request and cancellation under load\n'
  for family in ${FAMILIES}; do
    for mode in fail oversize cancel; do sample "${family}" 100000 "${cpus}" 200 "${mode}"; done
  done

  printf '== real processes\n'
  local program
  program="$(type -P true)"
  for _ in 1 2 3; do
    for family in chain fanout; do
      for w in ${counts}; do sample "${family}" 1000 "${w}" 0 exec "${program}"; done
    done
  done

  local rc=0
  python3 -I "${HERE}/summarize.py" "${RAW}" "${logs}/summary.tsv" "${logs}/checks.tsv" || rc=$?
  printf '\n'
  column -t -s "$(printf '\t')" "${logs}/checks.tsv"
  printf 'rows: %s, skips: %s\n' "$(($(wc -l < "${RAW}") - 1))" "$(wc -l < "${SKIPS}")"
  printf 'logs: %s\n' "${logs}"

  if [[ "${rc}" -ne 0 ]]; then FAILED="${FAILED} checks"; fi
  if [[ -n "${FAILED}" ]]; then
    result INV-0006 FAIL "failed:${FAILED}"
    return 1
  fi
  result INV-0006 PASS
}

main "$@"
