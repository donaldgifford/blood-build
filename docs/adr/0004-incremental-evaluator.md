---
id: ADR-0004
title: "Incremental evaluator"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# ADR-0004: Incremental evaluator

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

Keep the observation interface generic. Evaluate upstream reuse against an independent counting executor.

<!--docz:summary:end-->

<!--docz:context:start-->
## Context

This decision is one of the twelve open decisions behind [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md). It stays Proposed until its evidence exists. Start with [INV-0003](../investigation/0003-build-the-three-action-oracle.md). Record the evidence, reviewer and decision date here before changing status to Accepted.

<!--docz:context:end-->

<!--docz:decision:start-->
## Decision

Keep the observation interface generic. Evaluate upstream reuse against an independent counting executor.

### Supporting Data

[INV-0003](../investigation/0003-build-the-three-action-oracle.md) passed on 2026-12-30. An independent in-memory evaluator with a counting executor passes the whole edit matrix in both action orders and agrees with a clean evaluation on every row. It tracks negative reads and replaces obsolete edges. Upstream reuse has not yet been measured against it. No reviewer or decision date is recorded yet.

<!--docz:decision:end-->

<!--docz:consequences:start-->
## Consequences

<!--docz:positive:start-->
### Positive

- Content and absence changes are caught, which timestamp-only invalidation misses.

<!--docz:positive:end-->

<!--docz:negative:start-->
### Negative

- The evaluator must track negative reads and replace obsolete edges.

<!--docz:negative:end-->

<!--docz:neutral:start-->
### Neutral

- Choose the smallest implementation passing the entire edit matrix.

<!--docz:neutral:end-->
<!--docz:consequences:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- Timestamp-only invalidation misses content and absence changes.
- Reusing the whole compiler would import unrelated semantics.

<!--docz:alternatives:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0003](../investigation/0003-build-the-three-action-oracle.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
