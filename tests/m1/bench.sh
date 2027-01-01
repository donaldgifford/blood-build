#!/usr/bin/env bash
#
# Time bb on the hello fixture and write raw samples in the row format of
# DESIGN-0007. It measures bb alone. It is not the comparison that
# DESIGN-0007 describes: no other tool runs.
#
# Each scenario has three warmups that are not timed, then 30 trials. The
# scenario's preconditions are restored before every one. A timing is kept
# only if the build exited 0 and bin/hello prints the expected text.
#
# Usage: bench.sh BB REPO WORK [WORKERS]
#   BB       the bb program
#   REPO     the repository root
#   WORK     a scratch directory outside the repository. It is emptied first.
#   WORKERS  the value for --jobs. The default is 4.
#
# Needs GNU date and GNU time (set GNU_TIME, default /usr/bin/time),
# sha256sum, sort, awk and cc. Linux only. Writes WORK/bench.csv and
# WORK/summary.tsv.

set -uo pipefail

readonly WARMUPS=3
readonly TRIALS=30
readonly SCENARIOS="fresh noop equivalent-output restore-outputs"

BB=""
REPO=""
WS=""
CSV=""
WORKERS=4
TIME_BIN="${GNU_TIME:-/usr/bin/time}"
FAILED=0

err() { printf '%s\n' "$*" >&2; }

# reset: a workspace with a warm store and every output in place.
reset() {
  rm -rf "${WS}"
  mkdir -p "${WS}"
  cp "${REPO}/fixtures/hello/gen.sh" "${REPO}/fixtures/hello/main.c" "${REPO}/fixtures/hello/bb.json" "${WS}/"
  "${BB}" build -C "${WS}" --jobs "${WORKERS}" > /dev/null 2>&1
}

# prepare SCENARIO: the preconditions of one sample.
prepare() {
  case "$1" in
    fresh)
      rm -rf "${WS}/.bb" "${WS}/gen" "${WS}/obj" "${WS:?}/bin"
      ;;
    noop) ;;
    equivalent-output)
      # A comment changes main.c and not the object made from it.
      cp "${REPO}/fixtures/hello/main.c" "${WS}/main.c"
      "${BB}" build -C "${WS}" --jobs "${WORKERS}" > /dev/null 2>&1
      printf '// %s\n' "${RANDOM}${RANDOM}" >> "${WS}/main.c"
      ;;
    restore-outputs)
      rm -rf "${WS}/gen" "${WS}/obj" "${WS:?}/bin"
      ;;
    *) ;;
  esac
}

# sample SCENARIO TRIAL: one timed build. TRIAL 0 is a warmup and writes no row.
sample() {
  local scenario="$1" trial="$2" start end rc=0 ran hits peak digest
  prepare "${scenario}"
  start="$(date +%s%N)"
  "${TIME_BIN}" -f '%M' -o "${WS}.peak" "${BB}" build -C "${WS}" --jobs "${WORKERS}" > "${WS}.out" 2> "${WS}.err" || rc=$?
  end="$(date +%s%N)"
  [[ "${trial}" -eq 0 ]] && return
  if [[ "${rc}" -ne 0 || "$("${WS}/bin/hello" 2>&1)" != "$(cat "${REPO}/fixtures/hello/expected/stdout.txt")" ]]; then
    FAILED=$((FAILED + 1))
    err "bench.sh: ${scenario} trial ${trial} is not a correct build (exit ${rc}) and is not recorded"
    return
  fi
  ran="$(sed -n 's/^bb: [0-9]* actions, \([0-9]*\) ran, .*/\1/p' "${WS}.out")"
  hits="$(sed -n 's/^bb: .* ran, \([0-9]*\) from the store$/\1/p' "${WS}.out")"
  # GNU time reports, in kilobytes, the largest resident set of any one
  # process of the build: bb or a tool it ran. It is not a sum.
  peak=$(($(tail -n 1 "${WS}.peak") * 1024))
  digest="$(sha256sum "${WS}/bin/hello" | cut -d' ' -f1)"
  printf 'bb,%s,%s,%s,hello,%s,%s,%s,%s,%s,%s,%s,%s,%s\n' \
    "${VERSION}" "${COMMIT}" "${HOST}" "${scenario}" "${trial}" "${WORKERS}" \
    "$(awk -v a="${start}" -v b="${end}" 'BEGIN { printf "%.3f", (b - a) / 1000000 }')" \
    "${peak}" "${ran}" "${hits}" "${digest}" "${rc}" >> "${CSV}"
}

# summarize: median, nearest-rank p95 and range of wall_ms for each scenario.
summarize() {
  local scenario
  printf 'scenario\ttrials\tmedian_ms\tp95_ms\tmin_ms\tmax_ms\tactions_run\tcache_hits\tpeak_mib_max\n'
  for scenario in ${SCENARIOS}; do
    awk -F, -v s="${scenario}" '$6 == s { print $9 "\t" $11 "\t" $12 "\t" $10 }' "${CSV}" | sort -n \
      | awk -F'\t' -v s="${scenario}" '
          { w[NR] = $1; ran = $2; hits = $3; if ($4 > peak) peak = $4 }
          END {
            if (NR == 0) { exit }
            med = (NR % 2) ? w[(NR + 1) / 2] : (w[NR / 2] + w[NR / 2 + 1]) / 2
            rank = int(NR * 0.95); if (rank < NR * 0.95) rank++
            printf "%s\t%d\t%.1f\t%.1f\t%.1f\t%.1f\t%s\t%s\t%.1f\n", s, NR, med, w[rank], w[1], w[NR], ran, hits, peak / 1048576
          }'
  done
}

main() {
  if (( $# < 3 || $# > 4 )); then
    err "usage: bench.sh BB REPO WORK [WORKERS]"
    exit 2
  fi
  BB="$1"
  REPO="$2"
  local work="$3" tool scenario trial
  WORKERS="${4:-4}"
  for tool in sha256sum sort awk cc "${TIME_BIN}"; do
    if ! command -v "${tool}" > /dev/null; then
      err "bench.sh: ${tool} is not on PATH"
      exit 2
    fi
  done
  case "${work}" in
    /*) ;;
    *)
      err "bench.sh: WORK must be an absolute path"
      exit 2
      ;;
  esac
  rm -rf "${work}"
  mkdir -p "${work}"
  WS="${work}/ws"
  CSV="${work}/bench.csv"
  VERSION="m1"
  COMMIT="$(git -C "${REPO}" rev-parse --short=12 HEAD 2> /dev/null || printf unknown)"
  HOST="$(uname -s)-$(uname -m)"
  readonly VERSION COMMIT HOST

  printf 'tool,version,commit,host,fixture,scenario,trial,workers,wall_ms,peak_bytes,actions_run,cache_hits,output_digest,exit_code\n' > "${CSV}"
  for scenario in ${SCENARIOS}; do
    reset
    for trial in $(seq 1 "${WARMUPS}"); do sample "${scenario}" 0; done
    for trial in $(seq 1 "${TRIALS}"); do sample "${scenario}" "${trial}"; done
  done
  summarize > "${work}/summary.tsv"
  cat "${work}/summary.tsv"
  printf 'failed trials: %s\n' "${FAILED}"
  [[ "${FAILED}" -eq 0 ]]
}

main "$@"
