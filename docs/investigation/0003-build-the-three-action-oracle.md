---
id: INV-0003
title: "Build the three-action oracle"
status: Open
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# INV-0003: Build the three-action oracle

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

Does a tiny in-memory evaluator give correct output and pruning for the three-action fixture across the whole edit matrix, in both action orders?

<!--docz:question:end-->

<!--docz:hypothesis:start-->
## Hypothesis

_Not covered in the imported source document._

<!--docz:hypothesis:end-->

<!--docz:context:start-->
## Context

Spike 02 of the phase zero plan in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md). Record the result there.

**Triggered by:** RFC-0001, ADR-0004, DESIGN-0002

<!--docz:context:end-->

<!--docz:approach:start-->
## Approach

Implement a tiny in-memory evaluator with a counting executor. Use UTF-8 files a, b, c and d containing A, B, C and D respectively, each followed by a newline. Strip text from the first # onward and trim whitespace from each input. Action L concatenates a and b, R concatenates c and d, and F joins L and R with a slash. Initial output is `AB/CD`.

Start each row from a fresh copy of the warmed baseline except the first. Compare the result with an independent clean evaluation. Count executed actions separately from visited nodes.

| Change | Expected execution | Result |
|---|---|---|
| Cold build | L, R, F | AB/CD |
| Repeat or touch a | None | AB/CD |
| Replace a with X | L, F | XB/CD |
| Replace c with Y | R, F | AB/YD |
| Replace a with A#comment | L only | AB/CD |
| Delete b | Fail before serving F | Missing input |
| Add an edge from F back into L creating a cycle | Reject graph | Cycle path |

Reverse the order of independent actions and repeat. Then add optional configuration switching L from b to d. After switching, changing b must no longer affect L. Creating or deleting the optional configuration must trigger revalidation.

### Acceptance and evidence

Retain node visits, observed inputs, execution counts and final bytes per row. Pass only with correct output and pruning in both orders. Transfer the same fixture to the disk-backed test in [INV-0004](0004-recover-a-persistent-build-after-interruption.md).

<!--docz:approach:end-->

<!--docz:environment:start-->
## Environment

| Component | Version / Value |
| --------- | --------------- |
| Evaluator | In-memory, with a counting executor |
| Fixture | Files a, b, c and d; actions L, R and F |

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
- [ADR-0004](../adr/0004-incremental-evaluator.md)
- [DESIGN-0002](../design/0002-incremental-computation-and-dependency-tracking.md)
- [INV-0004](0004-recover-a-persistent-build-after-interruption.md)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
