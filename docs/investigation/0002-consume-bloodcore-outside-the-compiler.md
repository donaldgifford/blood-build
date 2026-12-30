---
id: INV-0002
title: "Consume blood_core outside the compiler"
status: Open
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# INV-0002: Consume blood_core outside the compiler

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

Does blood_core load outside the compiler workspace, do its public helpers work for an independent consumer, and does a generic stage fit without misusing a compiler phase?

<!--docz:question:end-->

<!--docz:hypothesis:start-->
## Hypothesis

_Not covered in the imported source document._

<!--docz:hypothesis:end-->

<!--docz:context:start-->
## Context

Spike 01 of the phase zero plan in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md). Record the result there.

**Triggered by:** RFC-0001, ADR-0003, ADR-0004, INV-0008

<!--docz:context:end-->

<!--docz:approach:start-->
## Approach

Begin in the upstream checkout from [INV-0001](0001-reproduce-the-compiler-toolchain.md). Create a fresh workspace with no compiler member. This is an experiment in package isolation. A missing dependency is useful evidence.

```bash
set -eu
trial=$(mktemp -d)
mkdir -p "$trial/pkg"
cp -R pkg/core "$trial/pkg/core"
cp LICENSE "$trial/LICENSE"
cd "$trial"
printf '%s\n' 'Workspace { members: ["pkg/core"] }' > workspace.blood
blood load --stage-only .
blood check pkg/core/
blood test pkg/core/
```

Use a fresh store and the seed's bundled standard library. Record missing dependencies, then add only the required pinned packages. Add a second consumer package that imports the public types. Generate an input digest, serialize and decode a record, and implement a stage observing two named inputs.

Run permutations of the same observations, repeated identical reads, conflicting reads and absent versus empty input. Require equal keys for equivalent observations, explicit rejection of contradictions and distinct identity for absence. Attempt to model an arbitrary external command without misusing a compiler phase.

### Acceptance and evidence

Report separately whether the package loads, whether public helpers work, and whether a generic stage fits. Capture the minimal dependency closure. If compiler-only types leak, isolate helpers or use an independent model. Update [ADR-0003](../adr/0003-core-package-consumption.md) and [ADR-0004](../adr/0004-incremental-evaluator.md).

<!--docz:approach:end-->

<!--docz:environment:start-->
## Environment

| Component | Version / Value |
| --------- | --------------- |
| Host | Linux x86-64, disposable checkout |
| Upstream Blood revision | [`7be318d`](https://github.com/anomalyco/blood/tree/7be318d35b54b3aa3c11fc0e2386181ccc1b8014) |
| Checkout | The upstream checkout from [INV-0001](0001-reproduce-the-compiler-toolchain.md) |
| Store and standard library | A fresh store and the seed's bundled standard library |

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
- [ADR-0003](../adr/0003-core-package-consumption.md)
- [ADR-0004](../adr/0004-incremental-evaluator.md)
- [INV-0008](0008-blood-compiler-and-core-package-assessment.md)
- [INV-0001](0001-reproduce-the-compiler-toolchain.md)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
