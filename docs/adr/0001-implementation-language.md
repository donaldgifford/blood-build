---
id: ADR-0001
title: "Implementation language"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# ADR-0001: Implementation language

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

Use Blood for the engine and CLI on Linux x86-64.

<!--docz:summary:end-->

<!--docz:context:start-->
## Context

This decision is one of the twelve open decisions behind [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md). It stays Proposed until its evidence exists. Start with [INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md). Record the evidence, reviewer and decision date here before changing status to Accepted.

<!--docz:context:end-->

<!--docz:decision:start-->
## Decision

Use Blood for the engine and CLI on Linux x86-64.

### Supporting Data

[INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md) passed on 2026-12-30: seed v0.0.28 checked and tested `pkg/core`, built the compiler from the pin, and the new compiler checked `pkg/core`. No reviewer or decision date is recorded yet.

<!--docz:decision:end-->

<!--docz:consequences:start-->
## Consequences

<!--docz:positive:start-->
### Positive

- Answers the Blood systems experiment, which a Rust or Go engine would leave unanswered.

<!--docz:positive:end-->

<!--docz:negative:start-->
### Negative

- The engine depends on a pre-alpha compiler.

<!--docz:negative:end-->

<!--docz:neutral:start-->
### Neutral

- Keep compiler upgrades isolated.
- Revisit if the self-build or process tests expose an unresolved runtime blocker.

<!--docz:neutral:end-->
<!--docz:consequences:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- A Rust or Go engine would reduce dependence on a pre-alpha compiler but would leave the Blood systems experiment unanswered.

<!--docz:alternatives:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
