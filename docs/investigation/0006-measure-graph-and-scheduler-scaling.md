---
id: INV-0006
title: "Measure graph and scheduler scaling"
status: Open
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# INV-0006: Measure graph and scheduler scaling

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

Do the graph and scheduler give identical outputs across worker counts, with correct dependency ordering, bounded concurrency and clean cancellation, as graphs grow from 1,000 to one million nodes?

<!--docz:question:end-->

<!--docz:hypothesis:start-->
## Hypothesis

_Not covered in the imported source document._

<!--docz:hypothesis:end-->

<!--docz:context:start-->
## Context

Spike 05 of the phase zero plan in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md). Record the result there.

**Triggered by:** RFC-0001, ADR-0007, ADR-0008, DESIGN-0004

<!--docz:context:end-->

<!--docz:approach:start-->
## Approach

Generate chain, balanced tree, repeated diamond and wide fan-out graphs. Assign stable integer IDs and retain the seed, node count, edge count and generator revision. Start with 1,000 nodes and progress through 10,000, 100,000 and one million. Attempt ten million only within a predeclared memory budget.

1. Evaluate deterministic in-memory actions with one worker, then 2, 4 and the available CPU count.
2. Change one leaf and then a shared root. Compare executed IDs with a serial reference.
3. Repeat with simulated CPU and memory costs. Log peak reservations and prove they never exceed capacity.
4. Insert one failing branch, one oversized request and cancellation under load. Verify that waiters drain and permits return.
5. Repeat representative sizes with the real runner to separate queue overhead from process startup.

Record build, validation, invalidation and recovery times. Estimate incremental bytes per node using the difference between two sizes of the same graph family. Capture edge density alongside memory.

### Acceptance and evidence

Require identical outputs across worker counts, correct dependency ordering, bounded concurrency and clean cancellation. Report the largest measured graph and any budget-limited skips. Follow the benchmark protocol in [DESIGN-0007](../design/0007-benchmark-protocol-and-comparison-rules.md).

<!--docz:approach:end-->

<!--docz:environment:start-->
## Environment

| Component | Version / Value |
| --------- | --------------- |
| Graph families | Chain, balanced tree, repeated diamond and wide fan-out |
| Graph sizes | 1,000 to one million nodes; ten million only within a predeclared memory budget |
| Workers | 1, 2, 4 and the available CPU count |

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
- [ADR-0007](../adr/0007-worker-scheduling.md)
- [ADR-0008](../adr/0008-daemon-lifecycle.md)
- [DESIGN-0004](../design/0004-scheduling-process-execution-and-isolation.md)
- [DESIGN-0007](../design/0007-benchmark-protocol-and-comparison-rules.md)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
