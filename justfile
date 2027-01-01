# blood-build — task runner
#
# Project automation via just. Run `mise install` first for the pinned tools.

set shell := ["bash", "-eu", "-o", "pipefail", "-c"]

# Default: list recipes
_default:
    @just --list --unsorted

# ─── Lint & format ─────────────────────────────────────────────────

# Lint everything spanning the repo: markdown, yaml, workflows, docz documents
[group('lint')]
lint: lint-md lint-yaml lint-actions lint-docs
    @echo "✓ Repo-wide lint passed"

# Run markdownlint-cli2
[group('lint')]
lint-md:
    @markdownlint-cli2 "**/*.md" "#.claude" "#CHANGELOG.md" "#docs/blood"

# Run markdownlint-cli2 with --fix
[group('lint')]
lint-md-fix:
    @markdownlint-cli2 --fix "**/*.md" "#.claude" "#CHANGELOG.md" "#docs/blood"

# Run yamllint
[group('lint')]
lint-yaml:
    @yamllint .

# Run yamlfmt
[group('lint')]
fmt-yaml:
    @yamlfmt .

# Lint GitHub Actions workflows
[group('lint')]
lint-actions:
    @actionlint

# Validate docz documents and their indexes
[group('lint')]
lint-docs:
    @docz validate --strict

# Format the given files with prettier (docz documents are not wrapped, so no repo-wide run)
[group('lint')]
fmt-prettier +files:
    @prettier --write {{files}}

# ─── Blood ──────────────────────────────────────────────────────────

# Toolchain version on PATH, such as 0.0.26
blood_version := `blood --version 2>/dev/null | awk '{print $2}' || echo unknown`

# Fetch upstream docs and release notes into docs/blood/VERSION (not committed)
[group('blood')]
blood-docs version=blood_version:
    @tools/blood-docs/sync.sh {{version}}

# Replace the committed .claude/skills/blood with VERSION's upstream skill
[group('blood')]
blood-skill version=blood_version:
    @tools/blood-docs/sync.sh {{version}} --skill

# Show what changed in the Blood API for VERSION
[group('blood')]
blood-api-diff version=blood_version:
    @test -f docs/blood/{{version}}/api-diff.txt || tools/blood-docs/sync.sh {{version}}
    @cat docs/blood/{{version}}/UPGRADE.md docs/blood/{{version}}/api-diff.txt

# Install the compiler workspace.blood pins, checked against tools/blood-toolchain/SHA256SUMS
[group('blood')]
blood-install:
    @tools/blood-toolchain/install.sh

# Where the gate keeps its compiler store: outside the repository, so no .blood/ lands beside sources
blood_db := env("BLOOD_GATE_DB", cache_directory() / "blood-build" / "db")

# Check and lint every workspace member with the compiler workspace.blood pins
[group('blood')]
blood-check:
    @blood --db "{{blood_db}}" check
    @blood --db "{{blood_db}}" lint

# Run every workspace member's tests
[group('blood')]
test:
    #!/usr/bin/env bash
    set -euo pipefail
    shopt -s nullglob
    members=(cmd/*/package.blood pkg/*/package.blood internal/*/package.blood)
    if (( ${#members[@]} == 0 )); then
      # blood test exits 2 when it finds no tests at all.
      echo "blood test: the workspace has no members yet"
      exit 0
    fi
    blood --db "{{blood_db}}" test --all-reaching

# Where the gate builds test programs and keeps their scratch state: outside the repository
blood_scratch := env("BLOOD_GATE_SCRATCH", cache_directory() / "blood-build" / "scratch")

# Run the INV-0004 recovery matrix against the store packages: kills at every publication boundary
[group('blood')]
test-recovery:
    @mkdir -p "{{blood_scratch}}/bin"
    @blood --db "{{blood_db}}" build storetest.main -o "{{blood_scratch}}/bin/storetest"
    @tests/recovery/run.sh "{{blood_scratch}}/bin/storetest" "{{blood_scratch}}/recovery"

# Run the M1 exit tests against bb: clean parity, no-op, relocation, cancellation and recovery
[group('blood')]
test-m1:
    @mkdir -p "{{blood_scratch}}/bin"
    @blood --db "{{blood_db}}" build bb.main -o "{{blood_scratch}}/bin/bb"
    @tests/m1/run.sh "{{blood_scratch}}/bin/bb" "{{justfile_directory()}}" "{{blood_scratch}}/m1"

# Build bb into DIR (default: ./build, which git ignores)
[group('blood')]
build DIR="build":
    @mkdir -p "{{DIR}}"
    blood --db "{{blood_db}}" build bb.main -o "{{DIR}}/bb"

# ─── Composite gates ────────────────────────────────────────────────

# Pre-commit gate
[group('gate')]
check: lint blood-check test test-recovery test-m1
    @echo "✓ Pre-commit checks passed"
