---
id: ADR-0005
title: "Persistence boundary"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# ADR-0005: Persistence boundary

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

Separate disposable graph records, action manifests and immutable blobs. Select the index after fault injection.

<!--docz:summary:end-->

<!--docz:context:start-->
## Context

This decision is one of the twelve open decisions behind [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md). It stays Proposed until its evidence exists. Start with [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md). Record the evidence, reviewer and decision date here before changing status to Accepted.

<!--docz:context:end-->

<!--docz:decision:start-->
## Decision

Separate disposable graph records, action manifests and immutable blobs. Select the index after fault injection.

### Supporting Data

[INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md) passed on 2026-12-30. A local store of blob files and manifest files recovered with no stale hit after a kill at each of six publication points on each of four actions, with and without its metadata directory. store_v2 was not tried, and power loss was not tested. No reviewer or decision date is recorded yet.

<!--docz:decision:end-->

<!--docz:consequences:start-->
## Consequences

<!--docz:positive:start-->
### Positive

- Supports independent repair and eviction.
- Artifact lifetime and crash behavior stay visible, where a single opaque database would hide them.

<!--docz:positive:end-->

<!--docz:negative:start-->
### Negative

- Initial wiring is less simple than with a single opaque compiler database.

<!--docz:negative:end-->

<!--docz:neutral:start-->
### Neutral

- Use upstream storage only if restart, concurrent publication and corruption tests pass.

<!--docz:neutral:end-->
<!--docz:consequences:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- A single opaque compiler database simplifies initial wiring but hides artifact lifetime and crash behavior.

<!--docz:alternatives:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
