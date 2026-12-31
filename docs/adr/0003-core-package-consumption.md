---
id: ADR-0003
title: "Core package consumption"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# ADR-0003: Core package consumption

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

Try blood_core unchanged behind a small adapter. Accept partial reuse when only pure helpers fit.

<!--docz:summary:end-->

<!--docz:context:start-->
## Context

This decision is one of the twelve open decisions behind [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md). It stays Proposed until its evidence exists. Start with [INV-0002](../investigation/0002-consume-bloodcore-outside-the-compiler.md). Record the evidence, reviewer and decision date here before changing status to Accepted.

<!--docz:context:end-->

<!--docz:decision:start-->
## Decision

Try blood_core unchanged behind a small adapter. Accept partial reuse when only pure helpers fit.

### Supporting Data

[INV-0002](../investigation/0002-consume-bloodcore-outside-the-compiler.md) ran on 2026-12-30. `blood_core` loads alone and its public helpers work for an independent consumer, but a generic stage must name a compiler `Phase` and `Facet`. That supports partial reuse behind an adapter. No reviewer or decision date is recorded yet.

<!--docz:decision:end-->

<!--docz:consequences:start-->
## Consequences

<!--docz:positive:start-->
### Positive

- Action compatibility is not coupled to upstream phase changes, as it would be if compiler types were copied into the public API.

<!--docz:positive:end-->

<!--docz:negative:start-->
### Negative

- Reuse may be partial, limited to the pure helpers that fit.

<!--docz:negative:end-->

<!--docz:neutral:start-->
### Neutral

- Require an independent consumer with a documented import closure.
- Reject dependencies on compiler internals in public values.

<!--docz:neutral:end-->
<!--docz:consequences:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- Copying compiler types into the public API couples action compatibility to upstream phase changes.
- A local implementation carries its own test burden.

<!--docz:alternatives:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0002](../investigation/0002-consume-bloodcore-outside-the-compiler.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
