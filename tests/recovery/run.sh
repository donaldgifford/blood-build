#!/usr/bin/env bash
#
# The recovery matrix of INV-0004, run against the engine's store packages.
#
# Every check starts a fresh process against workspace, metadata and artifact
# directories copied from a warmed baseline, and compares what it finds with a
# clean build made in empty directories. A fault kills the process with
# SIGKILL at a named publication boundary. Power loss is tested separately,
# by the cut sweep in pkg/cache.
#
# Usage: run.sh BIN WORK
#   BIN   the storetest program, built from internal/storetest
#   WORK  a scratch directory outside the repository. It is emptied first.
#
# Needs awk, cmp and dd on PATH. Prints the matrix to WORK/recovery.tsv and
# exits 1 if any row is a mismatch.

set -uo pipefail

readonly ORDER="L R F G"
readonly POINTS="mid-blob before-install after-install after-install-sync mid-manifest before-commit after-commit after-commit-sync"
readonly BIG_BYTES=16777216

BIN=""
ROOT=""
ROWS=""
CLEAN=""
FAILED=""
N=0

err() { printf '%s\n' "$*" >&2; }

# blob_sums DIR: the digest of every blob, as one text.
blob_sums() {
  local f
  for f in "$1"/cas/blobs/*; do
    "${BIN}" hash "${f}"
  done
}

# switch_step DIR CASE INJECTION EXPECTED RESULT: build the switched graph in
# DIR and compare with a clean build of the same inputs.
switch_step() {
  local dir="$1" problem=""
  CLEAN="${dir}/clean"
  rm -rf "${CLEAN}"
  mkdir -p "${CLEAN}/ws"
  find "${dir}/ws" -maxdepth 1 -type f -exec cp {} "${CLEAN}/ws/" \;
  build "${CLEAN}"
  build "${dir}"
  [[ "$(field "${dir}/report" result)" == "$5" ]] || problem="result $(field "${dir}/report" result), expected $5"
  row "$2" "$3" "$4" "${dir}" "${dir}/ws" "${problem}"
}

# field FILE NAME: the value of the first NAME row in a build report.
field() { awk -F'\t' -v k="$2" '$1 == k { print $2; exit }' "$1"; }

# fresh NAME: copy the warmed baseline into a new state directory and print it.
fresh() {
  local dir="${ROOT}/case/$1"
  rm -rf "${dir}"
  mkdir -p "${dir}"
  cp -a "${ROOT}/base/." "${dir}/"
  printf '%s\n' "${dir}"
}

# empty NAME: a state directory with the fixture inputs and no store.
empty() {
  local dir="${ROOT}/case/$1"
  rm -rf "${dir}"
  mkdir -p "${dir}/ws"
  cp "${ROOT}/inputs/"* "${dir}/ws/"
  printf '%s\n' "${dir}"
}

# build DIR [WS]: run one build in a fresh process. The report goes to DIR/report.
build() {
  local dir="$1" ws="${2:-$1/ws}"
  "${BIN}" build "${ws}" "${dir}/meta" "${dir}/cas" > "${dir}/report" 2> "${dir}/stderr"
}

# sound DIR [WS]: every record names a blob that hashes to its name, and
# every output matches the clean build in the report and on disk. Prints the
# first problem, or nothing.
sound() {
  local dir="$1" ws="${2:-$1/ws}" name problem
  problem="$("${BIN}" audit "${dir}/meta" "${dir}/cas" 2> /dev/null | head -n 1)"
  if [[ -n "${problem}" ]]; then
    printf '%s' "${problem}"
    return
  fi
  if [[ "$(grep '^out' "${dir}/report")" != "$(grep '^out' "${CLEAN}/report")" ]]; then
    printf 'output digests differ from the clean build'
    return
  fi
  for name in ${ORDER}; do
    if ! cmp -s "${ws}/out/${name}" "${CLEAN}/ws/out/${name}"; then
      printf 'materialized %s differs from the clean build' "${name}"
      return
    fi
  done
}

# row CASE INJECTION EXPECTED DIR [WS] [EXTRA]: check a finished build and
# record one row of the recovery matrix.
row() {
  local name="$1" injection="$2" expected="$3" dir="$4" ws="${5:-$4/ws}" extra="${6:-}"
  local executed problem verdict="ok"
  executed="$(field "${dir}/report" executed)"
  problem="$(sound "${dir}" "${ws}")"
  if [[ "$(field "${dir}/report" status)" != "ok" ]]; then
    problem="build status $(field "${dir}/report" status)"
  fi
  if [[ "${executed}" != "${expected}" ]]; then
    problem="executed ${executed}, expected ${expected}"
  fi
  if [[ -n "${extra}" ]]; then problem="${extra}"; fi
  if [[ -n "${problem}" ]]; then
    verdict="MISMATCH: ${problem}"
    FAILED="${FAILED} ${name}/${injection}"
  fi
  N=$((N + 1))
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${name}" "${injection}" "${expected}" "${executed}" \
    "$(field "${dir}/report" rejected)" "$(field "${dir}/report" restored)" \
    "$(field "${dir}/report" result)" "${verdict}" >> "${ROWS}"
}

# expected_after ACTION POINT: what a restart must execute after a kill at
# POINT while publishing ACTION, starting from an empty store.
expected_after() {
  local action="$1" point="$2" out="" seen=0 name
  for name in ${ORDER}; do
    if [[ "${name}" == "${action}" ]]; then
      seen=1
      [[ "${point}" == after-commit* ]] && continue
    fi
    [[ "${seen}" -eq 1 ]] && out="${out:+${out},}${name}"
  done
  printf '%s\n' "${out:-none}"
}

# kill_at DIR ACTION POINT: run a build that kills itself. Prints a problem
# unless it died from SIGKILL and left no record naming a partial file.
kill_at() {
  local dir="$1" rc=0
  BB_FAULT="$3:$2" "${BIN}" build "${dir}/ws" "${dir}/meta" "${dir}/cas" \
    > "${dir}/killed.report" 2> /dev/null || rc=$?
  if [[ "${rc}" -ne 137 ]]; then
    printf 'the faulted build exited %s, not 137' "${rc}"
  fi
}

# referenced DIR: every record present names an intact blob. Prints a problem or nothing.
referenced() {
  local problem
  problem="$("${BIN}" audit "$1/meta" "$1/cas" 2> /dev/null | head -n 1)"
  if [[ -n "${problem}" ]]; then
    printf 'after the kill: %s' "${problem}"
  fi
}

# edit CASE FILE TEXT EXPECTED RESULT: change one input of the warmed
# baseline and compare with a clean build of the same inputs. An empty TEXT
# overwrites the first byte of FILE.
edit() {
  local name="$1" file="$2" text="$3" expected="$4" want="$5" dir problem=""
  dir="$(fresh "edit-${file}-${expected}")"
  if [[ -n "${text}" ]]; then
    # shellcheck disable=SC2059
    printf "${text}" > "${dir}/ws/${file}"
  else
    printf 'Z' | dd of="${dir}/ws/${file}" bs=1 count=1 conv=notrunc 2> /dev/null
  fi
  CLEAN="${dir}/clean"
  mkdir -p "${CLEAN}/ws"
  cp "${dir}/ws/"[a-d] "${dir}/ws/big.bin" "${CLEAN}/ws/"
  build "${CLEAN}"
  build "${dir}"
  [[ "$(field "${dir}/report" result)" == "${want}" ]] || problem="result $(field "${dir}/report" result), expected ${want}"
  row "${name}" "edit ${file}" "${expected}" "${dir}" "${dir}/ws" "${problem}"
  CLEAN="${ROOT}/clean"
}

wait_for() {
  local i
  for i in $(seq 1 500); do
    [[ -e "$1" ]] && return 0
    sleep 0.01
  done
  return 1
}

matrix() {
  local dir problem action point expected before after rc pid digest m

  # Restart with all data intact.
  dir="$(fresh intact)"
  build "${dir}"
  row "Restart with all data intact" none none "${dir}"

  # Delete the materialized final output.
  dir="$(fresh delete-output)"
  rm "${dir}/ws/out/F"
  build "${dir}"
  problem=""
  [[ "$(field "${dir}/report" restored)" == "F" ]] || problem="F was not restored from the store"
  row "Delete the materialized final output" none none "${dir}" "${dir}/ws" "${problem}"

  # Change a materialized copy.
  for action in F G; do
    dir="$(fresh "change-copy-${action}")"
    before="$(blob_sums "${dir}")"
    printf 'tampered' >> "${dir}/ws/out/${action}"
    after="$(blob_sums "${dir}")"
    problem=""
    [[ "${before}" == "${after}" ]] || problem="a cached blob changed with the materialized copy"
    build "${dir}"
    [[ "$(field "${dir}/report" restored)" == "${action}" ]] || problem="${action} was not restored"
    row "Change a materialized copy" "append to out/${action}" none "${dir}" "${dir}/ws" "${problem}"
  done

  # Kill at each publication boundary of each action, from an empty store.
  for action in ${ORDER}; do
    for point in ${POINTS}; do
      dir="$(empty "kill-${action}-${point}")"
      problem="$(kill_at "${dir}" "${action}" "${point}")"
      problem="${problem}$(referenced "${dir}")"
      build "${dir}"
      expected="$(expected_after "${action}" "${point}")"
      row "Kill ${point}" "${action}" "${expected}" "${dir}" "${dir}/ws" "${problem}"

      # The same fault with the metadata directory removed before the restart.
      dir="$(empty "kill-nometa-${action}-${point}")"
      problem="$(kill_at "${dir}" "${action}" "${point}")"
      rm -rf "${dir}/meta"
      build "${dir}"
      row "Kill ${point}, metadata removed" "${action}" "L,R,F,G" "${dir}" "${dir}/ws" "${problem}"
    done
  done

  # Orphaned bytes after an install with no commit are reclaimed.
  dir="$(empty orphan)"
  problem="$(kill_at "${dir}" F after-install)"
  "${BIN}" collect "${dir}/meta" "${dir}/cas" > "${dir}/collect"
  [[ "$(field "${dir}/collect" blobs)" == "1" ]] || problem="${problem} collect reclaimed $(field "${dir}/collect" blobs) blobs, expected 1"
  build "${dir}"
  row "Reclaim an orphaned blob" "kill after-install F, then collect" "F,G" "${dir}" "${dir}/ws" "${problem}"

  dir="$(empty partial)"
  problem="$(kill_at "${dir}" G mid-blob)"
  [[ -n "$(command ls "${dir}/cas/tmp")" ]] || problem="${problem} no partial file was left to reclaim"
  "${BIN}" collect "${dir}/meta" "${dir}/cas" > "${dir}/collect"
  [[ "$(field "${dir}/collect" temporaries)" == "1" ]] || problem="${problem} collect did not reclaim the partial file"
  build "${dir}"
  row "Reclaim a partial file" "kill mid-blob G, then collect" "G" "${dir}" "${dir}/ws" "${problem}"

  # Corrupt a blob: flip its first byte, or cut it short.
  for action in L F G; do
    digest="$(awk -F'\t' -v a="${action}=" '$1 == "out" && index($2, a) == 1 { sub(a, "", $2); print $2 }' "${ROOT}/clean/report")"
    dir="$(fresh "corrupt-${action}")"
    printf 'Z' | dd of="${dir}/cas/blobs/${digest}" bs=1 count=1 conv=notrunc 2> /dev/null
    build "${dir}"
    problem=""
    [[ "$(field "${dir}/report" rejected)" == "${action}" ]] || problem="the corrupt blob was not rejected"
    row "Corrupt a blob" "first byte of ${action}" "${action}" "${dir}" "${dir}/ws" "${problem}"

    dir="$(fresh "truncate-${action}")"
    : > "${dir}/cas/blobs/${digest}"
    build "${dir}"
    problem=""
    [[ "$(field "${dir}/report" rejected)" == "${action}" ]] || problem="the truncated blob was not rejected"
    row "Corrupt a blob" "truncate ${action}" "${action}" "${dir}" "${dir}/ws" "${problem}"
  done

  # A record with garbage in it is a miss. So is one cut short.
  dir="$(fresh bad-record)"
  for m in "${dir}"/meta/ac/*; do printf 'bb.result.v1 garbage' > "${m}"; done
  build "${dir}"
  row "Corrupt every record" garbage "L,R,F,G" "${dir}"

  dir="$(fresh short-record)"
  for m in "${dir}"/meta/ac/*; do
    head -c 100 "${m}" > "${m}.cut"
    mv "${m}.cut" "${m}"
  done
  build "${dir}"
  row "Corrupt every record" "cut to 100 bytes" "L,R,F,G" "${dir}"

  # Control: the comparison itself must notice wrong bytes.
  dir="$(fresh control)"
  printf 'Z' > "${dir}/ws/out/F"
  cp "${ROOT}/clean/report" "${dir}/report"
  problem="$(sound "${dir}")"
  N=$((N + 1))
  if [[ -n "${problem}" ]]; then
    printf 'Control: wrong bytes, no rebuild\toverwrite out/F\tnot run\tnot run\tnone\tnone\tZ\tok: the check reported "%s"\n' "${problem}" >> "${ROWS}"
  else
    printf 'Control: wrong bytes, no rebuild\toverwrite out/F\tnot run\tnot run\tnone\tnone\tZ\tMISMATCH: the check accepted a wrong output\n' >> "${ROWS}"
    FAILED="${FAILED} control"
  fi

  # Two publishers for one key, same output. A waits between install and commit.
  dir="$(empty two-same)"
  BB_PAUSE="after-install:F:${dir}/go" "${BIN}" build "${dir}/ws" "${dir}/meta" "${dir}/cas" > "${dir}/a.report" 2> /dev/null &
  pid=$!
  problem=""
  wait_for "${dir}/go.ready" || problem="publisher A never reached the pause"
  build "${dir}"
  : > "${dir}/go"
  wait "${pid}" || problem="${problem} publisher A failed"
  [[ "$(field "${dir}/a.report" conflicts)" == "none" ]] || problem="${problem} equal outputs were reported as a conflict"
  [[ "$(grep '^out' "${dir}/a.report")" == "$(grep '^out' "${dir}/report")" ]] || problem="${problem} the publishers disagree"
  row "Two publishers, equal output" "A paused after-install F" "F,G" "${dir}" "${dir}/ws" "${problem}"

  # Two publishers for one key, different output. The first commit is kept.
  dir="$(empty two-differ)"
  BB_SALT="x" BB_PAUSE="after-install:L:${dir}/go" "${BIN}" build "${dir}/ws" "${dir}/meta" "${dir}/cas" > "${dir}/a.report" 2> /dev/null &
  pid=$!
  problem=""
  wait_for "${dir}/go.ready" || problem="publisher A never reached the pause"
  build "${dir}"
  cp "${dir}/report" "${dir}/b.report"
  : > "${dir}/go"
  wait "${pid}" || true
  [[ "$(field "${dir}/a.report" conflicts)" == L:kept=* ]] || problem="${problem} no conflict was reported"
  [[ "$(field "${dir}/a.report" out)" == "$(field "${dir}/b.report" out)" ]] || problem="${problem} A did not adopt the committed output"
  "${BIN}" collect "${dir}/meta" "${dir}/cas" > "${dir}/collect"
  build "${dir}"
  row "Two publishers, different output" "A paused after-install L" none "${dir}" "${dir}/ws" "${problem}"

  # Ten unsynchronized pairs from an empty store.
  problem=""
  local i
  for i in 1 2 3 4 5 6 7 8 9 10; do
    dir="$(empty "race-${i}")"
    "${BIN}" build "${dir}/ws" "${dir}/meta" "${dir}/cas" > "${dir}/a.report" 2> /dev/null &
    pid=$!
    build "${dir}" || problem="race ${i}: publisher B failed"
    wait "${pid}" || problem="race ${i}: publisher A failed"
    [[ "$(grep '^out' "${dir}/a.report")" == "$(grep '^out' "${ROOT}/clean/report")" ]] || problem="race ${i}: A differs from clean"
    [[ -z "$(sound "${dir}")" ]] || problem="race ${i}: $(sound "${dir}")"
  done
  build "${dir}"
  row "Two publishers, unsynchronized" "ten pairs" none "${dir}" "${dir}/ws" "${problem}"

  # Force eviction with an active reader.
  dir="$(fresh evict)"
  digest="$(awk -F'\t' '$1 == "out" && index($2, "G=") == 1 { sub("G=", "", $2); print $2 }' "${ROOT}/clean/report")"
  "${BIN}" hold "${dir}/cas" "${digest}" "${dir}/go" > "${dir}/reader" 2> /dev/null &
  pid=$!
  problem=""
  wait_for "${dir}/go.ready" || problem="the reader never opened the blob"
  "${BIN}" collect "${dir}/meta" "${dir}/cas" evict > "${dir}/collect"
  [[ ! -e "${dir}/cas/blobs/${digest}" ]] || problem="${problem} eviction left the blob"
  : > "${dir}/go"
  wait "${pid}" || problem="${problem} the active reader failed"
  [[ "$(field "${dir}/reader" reader)" == "complete" ]] || problem="${problem} the active reader read $(field "${dir}/reader" reader)"
  rc=0
  "${BIN}" hold "${dir}/cas" "${digest}" "${dir}/go" > "${dir}/late" 2> /dev/null || rc=$?
  [[ "${rc}" -eq 4 && "$(field "${dir}/late" reader)" == "missing" ]] || problem="${problem} a late reader did not get a clean miss"
  build "${dir}"
  row "Force eviction with an active reader" "evict all" "L,R,F,G" "${dir}" "${dir}/ws" "${problem}"

  # Evict one blob and keep its record.
  dir="$(fresh evict-one)"
  rm "${dir}/cas/blobs/${digest}"
  build "${dir}"
  row "Evict a blob, keep its record" "remove blob G" "G" "${dir}"

  # Relocate the input root.
  dir="$(fresh relocate)"
  mv "${dir}/ws" "${dir}/moved-elsewhere"
  build "${dir}" "${dir}/moved-elsewhere"
  problem=""
  [[ "$(grep '^key' "${dir}/report")" == "$(grep '^key' "${ROOT}/clean/report")" ]] || problem="keys changed with the input root"
  row "Relocate input root" none none "${dir}" "${dir}/moved-elsewhere" "${problem}"

  # Input edits against the warmed store. Each has its own clean build.
  edit "Replace a with X" a 'X\n' "L,F" "XB/CD"
  edit "Replace c with Y" c 'Y\n' "R,F" "AB/YD"
  edit "Replace a with A#comment" a 'A#comment\n' "L" "AB/CD"
  edit "Replace one byte of big.bin" big.bin "" "G" "AB/CD"

  # Remove the metadata directory with all else intact.
  dir="$(fresh no-meta)"
  rm -rf "${dir}/meta"
  build "${dir}"
  row "Remove the metadata directory" none "L,R,F,G" "${dir}"

  # The optional configuration file of INV-0003, across restarts. L reads cfg
  # when it exists, and cfg names the file that replaces b.
  export BB_GRAPH=switch
  dir="$(empty switch)"
  switch_step "${dir}" "Optional configuration absent" "cold build" "L,R,F,G" "AB/CD"
  printf 'd\n' > "${dir}/ws/cfg"
  switch_step "${dir}" "Create the configuration" "cfg names d" "L,F" "AD/CD"
  printf 'Z\n' > "${dir}/ws/b"
  switch_step "${dir}" "Change the input the configuration replaced" "b is Z" none "AD/CD"
  printf 'Q\n' > "${dir}/ws/d"
  switch_step "${dir}" "Change the input the configuration names" "d is Q" "L,R,F" "AQ/CQ"
  rm "${dir}/ws/cfg"
  switch_step "${dir}" "Delete the configuration" "b is Z, d is Q" "L,F" "AZ/CQ"
  printf 'B\n' > "${dir}/ws/b"
  printf 'D\n' > "${dir}/ws/d"
  switch_step "${dir}" "Return to the first inputs" "stored results are used" none "AB/CD"
  unset BB_GRAPH
  CLEAN="${ROOT}/clean"
}

main() {
  if (( $# != 2 )); then
    err "usage: run.sh BIN WORK"
    exit 2
  fi
  BIN="$1"
  local work="$2" tool
  for tool in awk cmp dd; do
    if ! command -v "${tool}" > /dev/null; then
      err "run.sh: ${tool} is not on PATH"
      exit 2
    fi
  done
  if [[ ! -x "${BIN}" ]]; then
    err "run.sh: ${BIN} is not an executable"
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
  ROWS="${work}/recovery.tsv"
  CLEAN="${ROOT}/clean"
  rm -rf "${ROOT}" "${ROWS}"

  # The fixture inputs. big.bin is seeded, so its bytes are the same in every state directory.
  mkdir -p "${ROOT}/inputs" "${ROOT}/case"
  printf 'A\n' > "${ROOT}/inputs/a"
  printf 'B\n' > "${ROOT}/inputs/b"
  printf 'C\n' > "${ROOT}/inputs/c"
  printf 'D\n' > "${ROOT}/inputs/d"
  awk -v n="${BIG_BYTES}" 'BEGIN { srand(4); while (n > 0) { printf "%07d\n", int(rand() * 10000000); n -= 8 } }' \
    > "${ROOT}/inputs/big.bin"

  printf 'case\tinjection\texpected_executed\texecuted\trejected\trestored\tresult\tverdict\n' > "${ROWS}"

  # The clean build: empty directories, one process.
  mkdir -p "${ROOT}/clean/ws" "${ROOT}/base/ws"
  cp "${ROOT}/inputs/"* "${ROOT}/clean/ws/"
  build "${ROOT}/clean" || FAILED="${FAILED} clean-build"
  local peak extra=""
  peak="$(field "${ROOT}/clean/report" peak_kb)"
  [[ "$(field "${ROOT}/clean/report" result)" == "AB/CD" ]] || extra="the clean build did not produce AB/CD"
  cmp -s "${ROOT}/clean/ws/out/G" "${ROOT}/inputs/big.bin" || extra="the large artifact is not a copy of its input"
  # Only Linux reports a peak here.
  if [[ "${peak}" != "unknown" && "${peak}" -ge $((BIG_BYTES / 1024 / 2)) ]]; then
    extra="peak memory ${peak} kB suggests whole-file buffering"
  fi
  row "Clean build" "none, peak ${peak} kB for a $((BIG_BYTES / 1048576)) MiB artifact" "L,R,F,G" "${ROOT}/clean" "${ROOT}/clean/ws" "${extra}"

  # The warmed baseline every intact-data case starts from.
  cp "${ROOT}/inputs/"* "${ROOT}/base/ws/"
  build "${ROOT}/base" || FAILED="${FAILED} base-build"
  rm -f "${ROOT}/base/report" "${ROOT}/base/stderr"

  matrix

  local bad
  bad="$(grep -c MISMATCH "${ROWS}" || true)"
  printf 'recovery matrix: %s rows, %s mismatches (%s)\n' "${N}" "${bad}" "${ROWS}"
  grep MISMATCH "${ROWS}" | sed 's/^/   /' || true
  if [[ -n "${FAILED}" ]]; then
    err "run.sh: failed:${FAILED}"
    exit 1
  fi
}

main "$@"
