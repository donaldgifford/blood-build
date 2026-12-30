---
id: ADR-0008
title: "Daemon lifecycle"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# ADR-0008: Daemon lifecycle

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

Make the one-shot path complete before adding an optional daemon. Persist reusable state independently of service lifetime.

<!--docz:summary:end-->

<!--docz:context:start-->
## Context

This decision is one of the twelve open decisions behind [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md). It stays Proposed until its evidence exists. Start with [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md). Record the evidence, reviewer and decision date here before changing status to Accepted.

<!--docz:context:end-->

<!--docz:decision:start-->
## Decision

Make the one-shot path complete before adding an optional daemon. Persist reusable state independently of service lifetime.

### Supporting Data

None yet. [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md) has not been run.

<!--docz:decision:end-->

<!--docz:consequences:start-->
## Consequences

<!--docz:positive:start-->
### Positive

- No environment has to take on a service's startup, stale state and shutdown behavior.

<!--docz:positive:end-->

<!--docz:negative:start-->
### Negative

- Gives up, for now, the analysis a mandatory service could retain efficiently.

<!--docz:negative:end-->

<!--docz:neutral:start-->
### Neutral

- Compare fresh-process warm-cache timings with resident runs.
- Add a daemon only when measured benefits justify its lifecycle costs.

<!--docz:neutral:end-->
<!--docz:consequences:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- A mandatory service could retain analysis efficiently but adds startup, stale state and shutdown behavior to every environment.

<!--docz:alternatives:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
