#!/usr/bin/env bash
#
# Fetch the upstream Blood docs, agent skill and release notes for one
# toolchain version into docs/blood/VERSION/. That directory is not committed.
#
# Usage: sync.sh [VERSION] [--skill]
#
# VERSION defaults to the installed `blood --version`.
# With --skill, also replace .claude/skills/blood with that version's skill.
# The skill is committed, so review the diff.

set -euo pipefail

readonly REPO_URL="https://github.com/anomalyco/blood"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly ROOT

work=""

err() { printf '%s\n' "$*" >&2; }

usage() {
  err "usage: sync.sh [VERSION] [--skill]   (VERSION like 0.0.26)"
}

cleanup() {
  if [[ -n "${work}" ]]; then
    rm -rf "${work}"
  fi
}

installed_version() {
  blood --version 2> /dev/null | awk '{print $2}'
}

main() {
  local version="" with_skill=false
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --skill)
        with_skill=true
        shift
        ;;
      -h | --help)
        usage
        return 0
        ;;
      -*)
        err "unknown flag: $1"
        usage
        return 2
        ;;
      *)
        if [[ -n "${version}" ]]; then
          usage
          return 2
        fi
        version="$1"
        shift
        ;;
    esac
  done

  if [[ -z "${version}" ]]; then
    version="$(installed_version || true)"
    if [[ -z "${version}" ]]; then
      err "blood is not on PATH; pass a VERSION"
      usage
      return 2
    fi
  fi
  if [[ ! "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    err "not a version: ${version}"
    usage
    return 2
  fi

  local tag="v${version}" dest="${ROOT}/docs/blood/${version}"
  # Only ever replace a directory this script wrote.
  if [[ -e "${dest}" && ! -f "${dest}/UPSTREAM" ]]; then
    err "${dest} exists and was not written by this script; move it away first"
    return 1
  fi

  work="$(mktemp -d)"
  trap cleanup EXIT

  if ! git -c advice.detachedHead=false clone --quiet --depth 1 \
    --branch "${tag}" --filter=blob:none --sparse "${REPO_URL}" \
    "${work}/src"; then
    err "could not fetch ${tag}; see ${REPO_URL}/releases for the tags that exist"
    return 1
  fi
  git -C "${work}/src" sparse-checkout set docs skills > /dev/null
  local commit
  commit="$(git -C "${work}/src" rev-parse HEAD)"

  mkdir -p "${work}/out"
  cp -R "${work}/src/docs" "${work}/src/skills" "${work}/out/"
  local file
  for file in AGENTS.md LICENSE; do
    if [[ -f "${work}/src/${file}" ]]; then
      cp "${work}/src/${file}" "${work}/out/"
    fi
  done

  # Release notes. Older releases may lack one or both.
  local asset
  for asset in api-diff.txt UPGRADE.md; do
    curl -fsSL "${REPO_URL}/releases/download/${tag}/${asset}" \
      -o "${work}/out/${asset}" || err "note: ${tag} has no ${asset}"
  done

  printf 'tag: %s\ncommit: %s\nsource: %s\n' "${tag}" "${commit}" "${REPO_URL}" \
    > "${work}/out/UPSTREAM"

  mkdir -p "$(dirname "${dest}")"
  rm -rf "${dest}"
  mv "${work}/out" "${dest}"
  printf 'synced %s to docs/blood/%s\n' "${tag}" "${version}"

  if [[ "${with_skill}" == true ]]; then
    local skill="${ROOT}/.claude/skills/blood"
    rm -rf "${skill}"
    mkdir -p "${skill}"
    # The skill's text only. Upstream's generator scripts need the compiler
    # checkout, so they are left in docs/blood.
    cp -R "${dest}/skills/blood/SKILL.md" "${dest}/skills/blood/references" \
      "${dest}/skills/blood/examples" "${skill}/"
    cp "${dest}/LICENSE" "${dest}/UPSTREAM" "${skill}/"
    printf 'replaced .claude/skills/blood with %s\n' "${tag}"
  fi
}

main "$@"
