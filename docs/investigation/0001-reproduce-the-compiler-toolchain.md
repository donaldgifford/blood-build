---
id: INV-0001
title: "Reproduce the compiler toolchain"
status: Open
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
| Host | Linux x86-64, disposable checkout |
| Upstream Blood revision | [`7be318d`](https://github.com/anomalyco/blood/tree/7be318d35b54b3aa3c11fc0e2386181ccc1b8014) |
| Seed compiler | The archive named by `seed.json` at the pin, SHA-256 verified |

<!--docz:environment:end-->

<!--docz:findings:start-->
## Findings

_Not yet run. No spike was run as part of the imported documentation package._

<!--docz:findings:end-->

<!--docz:conclusion:start-->
## Conclusion

**Answer:** <!-- Yes / No / Inconclusive -->

Not yet determined. The spike has not been run.

<!--docz:conclusion:end-->

<!--docz:recommendation:start-->
## Recommendation

Run the spike and record the result as described in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md).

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
