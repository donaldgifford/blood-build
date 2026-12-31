---
id: ADR-0007
title: "Worker scheduling"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# ADR-0007: Worker scheduling

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Summary](#summary)
- [Context](#context)
- [Decision](#decision)
  - [Supporting Data](#supporting-data)
- [Consequences](#consequences)
  - [Positive](#positive)
  - [Negative](#negative)
  - [Neutral](#neutral)
- [Alternatives Considered](#alternatives-considered)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:summary:start-->
## Summary

Use a bounded ready queue with CPU and memory reservations and a serial reference mode.

<!--docz:summary:end-->

<!--docz:context:start-->
## Context

This decision is one of the twelve open decisions behind [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md). It stays Proposed until its evidence exists. Start with [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md). Record the evidence, reviewer and decision date here before changing status to Accepted.

<!--docz:context:end-->

<!--docz:decision:start-->
## Decision

Use a bounded ready queue with CPU and memory reservations and a serial reference mode.

### Supporting Data

[INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md) passed its acceptance rules on 2026-12-30. A worker pool with CPU and memory reservations gave identical outputs at 1, 2, 4 and 16 workers on graphs of up to ten million nodes, and drained cleanly after failure, an oversized request and cancellation. One global lock cost about 80 ns a node and scaled negatively on wide graphs of free actions. With 2 microseconds of work per node it reached 3.9 times at 16 workers. The timings did not follow the full benchmark protocol. No reviewer or decision date is recorded yet.

<!--docz:decision:end-->

<!--docz:consequences:start-->
## Consequences

<!--docz:positive:start-->
### Positive

- Spawning is bounded, so it cannot exhaust resources.
- Independent branches do not sit idle behind a single worker.

<!--docz:positive:end-->

<!--docz:negative:start-->
### Negative

- None recorded in the source document.

<!--docz:negative:end-->

<!--docz:neutral:start-->
### Neutral

- Test deterministic results, failure propagation and lease release.
- Tune priority policy only with queue latency data.

<!--docz:neutral:end-->
<!--docz:consequences:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- Unbounded spawning can exhaust resources.
- A single worker leaves independent branches idle.

<!--docz:alternatives:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
