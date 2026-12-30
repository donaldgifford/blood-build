---
id: ADR-0011
title: "Native interoperability"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# ADR-0011: Native interoperability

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

Prefer tested standard library calls. Isolate any required native bindings in platform adapters.

<!--docz:summary:end-->

<!--docz:context:start-->
## Context

This decision is one of the twelve open decisions behind [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md). It stays Proposed until its evidence exists. Start with [INV-0005](../investigation/0005-run-and-cancel-native-tools.md). Record the evidence, reviewer and decision date here before changing status to Accepted.

<!--docz:context:end-->

<!--docz:decision:start-->
## Decision

Prefer tested standard library calls. Isolate any required native bindings in platform adapters.

### Supporting Data

None yet. [INV-0005](../investigation/0005-run-and-cancel-native-tools.md) has not been run.

<!--docz:decision:end-->

<!--docz:consequences:start-->
## Consequences

<!--docz:positive:start-->
### Positive

- Lifetime management, portability and cancellation testing stay simpler than with native calls embedded throughout the engine.

<!--docz:positive:end-->

<!--docz:negative:start-->
### Negative

- Each binding needs documented ownership, cleanup, error mapping and ABI assumptions.

<!--docz:negative:end-->

<!--docz:neutral:start-->
### Neutral

- Remove bindings when equivalent standard library behavior passes the same tests.

<!--docz:neutral:end-->
<!--docz:consequences:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- Embedding native calls throughout the engine complicates lifetime management, portability and cancellation testing.

<!--docz:alternatives:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0005](../investigation/0005-run-and-cancel-native-tools.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
