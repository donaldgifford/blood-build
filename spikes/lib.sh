# shellcheck shell=bash
#
# Shared helpers for the phase zero spike runners. Source it, do not run it.
#
# A runner works in a directory outside the repository: $SPIKE_WORK if set,
# else a fresh temporary directory. Set SPIKE_WORK to keep downloads, the
# upstream checkout and raw logs between runs.

readonly UPSTREAM_URL="https://github.com/anomalyco/blood"
readonly UPSTREAM_PIN="7be318d35b54b3aa3c11fc0e2386181ccc1b8014"

err() { printf '%s\n' "$*" >&2; }

# result ID VERDICT [REASON]: the one line a caller greps for.
result() {
  printf 'RESULT %s %s%s\n' "$1" "$2" "${3:+ $3}"
}

# need TOOL...: report BLOCKED-worthy missing tools. Returns 1 if any is missing.
need() {
  local tool missing=0
  for tool in "$@"; do
    if ! command -v "${tool}" > /dev/null 2>&1; then
      err "missing tool: ${tool}"
      missing=1
    fi
  done
  return "${missing}"
}

# work_dir: print the working directory, creating it.
work_dir() {
  local dir="${SPIKE_WORK:-}"
  if [[ -z "${dir}" ]]; then
    dir="$(mktemp -d)"
  fi
  mkdir -p "${dir}"
  (cd "${dir}" && pwd)
}

# step LOGDIR NAME CMD...: run CMD, tee its output to LOGDIR/NAME.log, and
# append "NAME<TAB>exit<TAB>seconds" to LOGDIR/steps.tsv. Returns CMD's status.
step() {
  local logdir="$1" name="$2"
  shift 2
  local start end rc=0
  printf '== %s: %s\n' "${name}" "$*"
  start="$(date +%s.%N)"
  "$@" > "${logdir}/${name}.log" 2>&1 || rc=$?
  end="$(date +%s.%N)"
  printf '%s\t%s\t%.1f\n' "${name}" "${rc}" "$(awk -v a="${start}" -v b="${end}" 'BEGIN { print b - a }')" \
    >> "${logdir}/steps.tsv"
  tail -n 3 "${logdir}/${name}.log" | sed 's/^/   /'
  return "${rc}"
}

# upstream_checkout DIR: clone upstream at the pin into DIR, or verify an
# existing checkout is at the pin and clean.
upstream_checkout() {
  local dir="$1"
  if [[ ! -d "${dir}/.git" ]]; then
    git clone --quiet "${UPSTREAM_URL}.git" "${dir}"
  fi
  git -C "${dir}" -c advice.detachedHead=false checkout --quiet --detach "${UPSTREAM_PIN}"
  local head
  head="$(git -C "${dir}" rev-parse HEAD)"
  if [[ "${head}" != "${UPSTREAM_PIN}" ]]; then
    err "checkout is at ${head}, not the pin"
    return 1
  fi
  if [[ -n "$(git -C "${dir}" status --porcelain)" ]]; then
    err "upstream checkout has local changes"
    return 1
  fi
}

# seed_install CHECKOUT DIR: download the seed archive the checkout's
# seed.json names, verify its SHA-256 against the linux-x86_64 entry, and
# extract it into DIR. Prints "TAG SHA256".
seed_install() {
  local checkout="$1" dir="$2"
  local manifest="${checkout}/.github/release/seed.json"
  local tag want version archive got
  tag="$(jq -r .tag "${manifest}")"
  want="$(jq -r '.sha256["linux-x86_64"]' "${manifest}")"
  version="${tag#v}"
  archive="${dir}/blood-${version}-linux-x86_64.tar.gz"
  mkdir -p "${dir}/bin"
  if [[ ! -f "${archive}" ]]; then
    curl -fsSL "${UPSTREAM_URL}/releases/download/${tag}/blood-${version}-linux-x86_64.tar.gz" \
      -o "${archive}"
  fi
  got="$(sha256sum "${archive}" | awk '{print $1}')"
  if [[ "${got}" != "${want}" ]]; then
    err "seed checksum mismatch: want ${want}, got ${got}"
    return 1
  fi
  if [[ ! -x "${dir}/bin/blood" ]]; then
    tar xzf "${archive}" -C "${dir}/bin"
  fi
  printf '%s %s\n' "${tag}" "${got}"
}
