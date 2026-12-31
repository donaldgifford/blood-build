---
id: INV-0001
title: "Reproduce the compiler toolchain"
status: Concluded
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# INV-0001: Reproduce the compiler toolchain

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Question](#question)
- [Hypothesis](#hypothesis)
- [Context](#context)
- [Approach](#approach)
  - [Acceptance and evidence](#acceptance-and-evidence)
- [Environment](#environment)
- [Findings](#findings)
  - [Result record](#result-record)
  - [Observation 1: every step exited zero](#observation-1-every-step-exited-zero)
  - [Observation 2: the warm rebuild is 23 times faster and byte-identical](#observation-2-the-warm-rebuild-is-23-times-faster-and-byte-identical)
  - [Observation 3: the self-built compiler is slower and reports no commit](#observation-3-the-self-built-compiler-is-slower-and-reports-no-commit)
  - [Observation 4: the host needed two adjustments](#observation-4-the-host-needed-two-adjustments)
  - [Not covered](#not-covered)
- [Conclusion](#conclusion)
- [Recommendation](#recommendation)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:question:start-->
## Question

Does the pinned seed compiler check and test `pkg/core`, build the compiler, and does the resulting binary check `pkg/core`?

<!--docz:question:end-->

<!--docz:hypothesis:start-->
## Hypothesis

_Not covered in the imported source document._

<!--docz:hypothesis:end-->

<!--docz:context:start-->
## Context

Spike 00 of the phase zero plan in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md). Record the result there.

**Triggered by:** RFC-0001, ADR-0001, ADR-0002

<!--docz:context:end-->

<!--docz:approach:start-->
## Approach

Use a disposable Linux x86-64 checkout. Install the host dependencies from the pinned upstream instructions. Obtain the official seed archive specified by [seed.json](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/.github/release/seed.json). Compare its SHA-256 to the matching platform entry before installation. Put that compiler first on PATH.

```bash
set -eu
git clone https://github.com/anomalyco/blood.git blood-upstream
cd blood-upstream
git checkout --detach 7be318d35b54b3aa3c11fc0e2386181ccc1b8014
git rev-parse HEAD
cat .github/release/seed.json
uname -a
clang --version
blood --version
work=$(mktemp -d)
blood load --stage-only .
blood check pkg/core/
blood test pkg/core/
blood build --dev blood.drive.main -o "$work/blood-new"
"$work/blood-new" --version
"$work/blood-new" check pkg/core/
```

Repeat the build with the same store and record elapsed time. Separate first-load cost from compiler execution. If the seed fails, capture its first diagnostic before changing any version.

### Acceptance and evidence

Retain versions, checksum, exit codes and timings. Pass when the seed checks and tests core, builds the compiler, and the resulting binary checks core. A development self-build alone does not prove release reproducibility.

<!--docz:approach:end-->

<!--docz:environment:start-->
## Environment

| Component | Version / Value |
| --------- | --------------- |
| Host | Linux 6.18.68 x86-64 (NixOS), 16 CPUs, 31 GiB memory |
| Upstream Blood revision | [`7be318d`](https://github.com/anomalyco/blood/tree/7be318d35b54b3aa3c11fc0e2386181ccc1b8014) |
| Seed compiler | v0.0.28, `blood 0.0.28 (#de7e0ab5, store vintage #b6a0044a)` |
| Seed archive SHA-256 | `6722f48ec0407017595c0539682077132385607710f1657e3766884a6483365b`, equal to the `linux-x86_64` entry in `seed.json` |
| Clang | 21.1.8 |
| Checkout | A disposable clone outside this repository, with its own `BLOOD_CACHE_DIR` |

<!--docz:environment:end-->

<!--docz:findings:start-->
## Findings

### Result record

| Field | Value |
| ----- | ----- |
| Date | 2026-12-30 |
| Operator | Claude Code, in a session run by Donald Gifford |
| Local commit | `9e992bc`, plus the uncommitted runner |
| Runner | [`spikes/inv-0001/run.sh`](../../spikes/inv-0001/run.sh) |
| Fixture digest | Not applicable. The input is the upstream checkout at the pin |
| Raw logs | Outside the repository, under `$SPIKE_WORK/logs/inv-0001`. The step table and toolchain manifest are kept in [`spikes/inv-0001/results/`](../../spikes/inv-0001/results/) |
| Verdict | Pass |
| Affected ADRs | [ADR-0001](../adr/0001-implementation-language.md), [ADR-0002](../adr/0002-upstream-version-policy.md) |

### Observation 1: every step exited zero

| Step | Command | Expected | Observed | Seconds |
| ---- | ------- | -------- | -------- | ------- |
| load | `blood load --stage-only .` | exit 0 | `ok: load` | 4.8 |
| seed-check-core | `blood check pkg/core/` | exit 0 | `ok: check` | 0.9 |
| seed-test-core | `blood test pkg/core/` | exit 0 | 27 picked, 27 passed, 0 failed, 0 skipped | 2.1 |
| build | `blood build --dev blood.drive.main -o blood-new` | exit 0 and a binary | `ok: built` | 52.3 |
| new-version | `blood-new --version` | exit 0 | `blood 0.0.28 (store vintage #b6a0044a)` | 0.0 |
| new-check-core | `blood-new check pkg/core/` | exit 0 | `ok: check` | 25.8 |
| rebuild | the build again, same store | exit 0 | `ok: built` | 2.3 |

The cache was empty before the first step.

### Observation 2: the warm rebuild is 23 times faster and byte-identical

The second build took 2.3 seconds against 52.3 seconds. The two binaries have the same SHA-256. The store for this one checkout grew to 3.3 GiB.

### Observation 3: the self-built compiler is slower and reports no commit

`blood-new check pkg/core/` took 25.8 seconds where the seed took 0.9. The new binary is an unoptimized `--dev` build. It also started from the same cache directory, so this run does not separate the two causes. Its `--version` line has no commit hash, unlike the seed's.

### Observation 4: the host needed two adjustments

- The seed is a generic dynamically linked binary. On NixOS it ran because `nix-ld` is enabled. Without `nix-ld` it would not start.
- Clang was not on PATH. The run used the Clang 21.1.8 that the host's packaged Blood depends on.

### Not covered

- Release reproducibility. A development self-build does not prove it.
- A second host, or a clean machine with nothing cached by the operating system.
- Whether `blood-new` is slow because it is a `--dev` build or for another reason.

<!--docz:findings:end-->

<!--docz:conclusion:start-->
## Conclusion

**Answer:** Yes. The seed compiler v0.0.28 checks and tests `pkg/core`, builds the compiler from the pinned source, and the resulting binary checks `pkg/core`.

<!--docz:conclusion:end-->

<!--docz:recommendation:start-->
## Recommendation

- Treat the pin and seed v0.0.28 as the working toolchain for [INV-0002](0002-consume-bloodcore-outside-the-compiler.md) through [INV-0007](0007-replay-a-bounded-bazel-action-graph.md).
- Record the host requirements in the development manifest that [ADR-0002](../adr/0002-upstream-version-policy.md) calls for: Clang 16 or newer on PATH, and on NixOS `nix-ld` or a packaged compiler.
- Use the seed, not a `--dev` self-build, for day-to-day work until the 25.8 second check is explained.
- [ADR-0001](../adr/0001-implementation-language.md) and [ADR-0002](../adr/0002-upstream-version-policy.md) now have their first evidence. They stay Proposed until a reviewer and decision date are recorded.

<!--docz:recommendation:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [ADR-0001](../adr/0001-implementation-language.md)
- [ADR-0002](../adr/0002-upstream-version-policy.md)
- [seed.json at the pin](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/.github/release/seed.json)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
