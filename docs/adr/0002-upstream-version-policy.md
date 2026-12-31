---
id: ADR-0002
title: "Upstream version policy"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# ADR-0002: Upstream version policy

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

Pin Blood source, seed archive digest and host toolchain in the development manifest.

<!--docz:summary:end-->

<!--docz:context:start-->
## Context

This decision is one of the twelve open decisions behind [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md). It stays Proposed until its evidence exists. Start with [INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md). Record the evidence, reviewer and decision date here before changing status to Accepted.

<!--docz:context:end-->

<!--docz:decision:start-->
## Decision

Pin Blood source, seed archive digest and host toolchain in the development manifest.

### Supporting Data

[INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md) passed on 2026-12-30: seed v0.0.28 checked and tested `pkg/core`, built the compiler from the pin, and the new compiler checked `pkg/core`. No reviewer or decision date is recorded yet.

<!--docz:decision:end-->

<!--docz:consequences:start-->
## Consequences

<!--docz:positive:start-->
### Positive

- Regressions stay reproducible, which following dev directly makes difficult.

<!--docz:positive:end-->

<!--docz:negative:start-->
### Negative

- Every upgrade needs a dedicated change with the core suite and fixture matrix.

<!--docz:negative:end-->

<!--docz:neutral:start-->
### Neutral

- Keep patches minimal and record an upstream issue for each.

<!--docz:neutral:end-->
<!--docz:consequences:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- Following dev directly makes regressions difficult to reproduce.
- A permanent fork would require backporting every runtime change.

<!--docz:alternatives:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
