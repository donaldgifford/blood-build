#!/usr/bin/env bash
#
# Install the Blood compiler that workspace.blood pins, checked against the
# SHA-256 committed beside this script.
#
# Usage: install.sh [--print-bin]
#
# The compiler lands in ${BLOOD_TOOLCHAINS:-$HOME/.blood/toolchains}/vX.Y.Z,
# which is where `blood toolchain install` puts it, so a `blood` already on
# PATH finds it too. With --print-bin, print only the directory that holds
# the `blood` binary.
#
# `blood toolchain install` checks an archive against the SHA256SUMS.txt of
# the same release. This script checks it against a hash this repository
# pins, and it needs no `blood` to start with.

set -euo pipefail

readonly RELEASES="https://github.com/anomalyco/blood/releases/download"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly ROOT
readonly SUMS="${ROOT}/tools/blood-toolchain/SHA256SUMS"

work=""

err() { printf '%s\n' "$*" >&2; }

cleanup() {
  if [[ -n "${work}" ]]; then
    rm -rf "${work}"
  fi
}

# Print the version workspace.blood pins, such as 0.0.29.
pinned_version() {
  local version
  version="$(sed -n 's/^[[:space:]]*toolchain:[[:space:]]*"\([0-9.]*\)".*/\1/p' "${ROOT}/workspace.blood")"
  if [[ -z "${version}" ]]; then
    err "install.sh: workspace.blood has no toolchain pin"
    return 1
  fi
  printf '%s\n' "${version}"
}

# Print the release's name for this host, such as linux-x86_64.
host_name() {
  local platform
  platform="$(uname -sm)"
  case "${platform}" in
    "Linux x86_64") printf 'linux-x86_64\n' ;;
    "Linux aarch64") printf 'linux-arm64\n' ;;
    "Darwin arm64") printf 'macos-arm64\n' ;;
    *)
      err "install.sh: no Blood release for ${platform}"
      return 1
      ;;
  esac
}

# Print the SHA-256 of a file.
sha256_of() {
  if command -v sha256sum > /dev/null; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

main() {
  local print_bin="no"
  if [[ "${1:-}" == "--print-bin" ]]; then
    print_bin="yes"
  elif (( $# > 0 )); then
    err "usage: install.sh [--print-bin]"
    exit 2
  fi

  local version host archive want dest got
  version="$(pinned_version)"
  host="$(host_name)"
  archive="blood-${version}-${host}.tar.gz"
  want="$(awk -v name="${archive}" '$2 == name {print $1}' "${SUMS}")"
  if [[ -z "${want}" ]]; then
    err "install.sh: ${SUMS} has no entry for ${archive}"
    exit 1
  fi
  dest="${BLOOD_TOOLCHAINS:-${HOME}/.blood/toolchains}/v${version}"

  if [[ -x "${dest}/blood" && "$(cat "${dest}/.archive-sha256" 2> /dev/null)" == "${want}" ]]; then
    if [[ "${print_bin}" == "no" ]]; then
      err "install.sh: ${dest} is already installed"
    fi
    printf '%s\n' "${dest}"
    return 0
  fi

  trap cleanup EXIT
  mkdir -p "$(dirname "${dest}")"
  # Stage beside the destination, so the final rename stays on one volume.
  work="$(mktemp -d "$(dirname "${dest}")/.install-${version}.XXXXXX")"
  curl -fsSL "${RELEASES}/v${version}/${archive}" -o "${work}/${archive}"
  got="$(sha256_of "${work}/${archive}")"
  if [[ "${got}" != "${want}" ]]; then
    err "install.sh: SHA-256 mismatch for ${archive}: got ${got}, expected ${want}"
    exit 1
  fi
  mkdir "${work}/install"
  tar -xzf "${work}/${archive}" -C "${work}/install"
  if [[ ! -x "${work}/install/blood" || ! -d "${work}/install/std-store" ]]; then
    err "install.sh: ${archive} does not hold blood and std-store at its root"
    exit 1
  fi
  printf '%s\n' "${want}" > "${work}/install/.archive-sha256"
  rm -rf "${dest}"
  mv "${work}/install" "${dest}"

  if [[ "${print_bin}" == "no" ]]; then
    err "install.sh: installed Blood ${version} in ${dest}"
  fi
  printf '%s\n' "${dest}"
}

main "$@"
