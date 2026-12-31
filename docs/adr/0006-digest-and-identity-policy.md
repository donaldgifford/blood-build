---
id: ADR-0006
title: "Digest and identity policy"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# ADR-0006: Digest and identity policy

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

Tag digests with algorithm and format version. Reserve a separate namespace for canonical REAPI messages.

<!--docz:summary:end-->

<!--docz:context:start-->
## Context

This decision is one of the twelve open decisions behind [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md). It stays Proposed until its evidence exists. Start with [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md). Record the evidence, reviewer and decision date here before changing status to Accepted.

<!--docz:context:end-->

<!--docz:decision:start-->
## Decision

Tag digests with algorithm and format version. Reserve a separate namespace for canonical REAPI messages.

### Supporting Data

[INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md) passed on 2026-12-30. Action keys built from workspace-relative paths and BLAKE3 content digests were identical after the input root moved, and a corrupted or truncated blob was rejected by its digest. No reviewer or decision date is recorded yet.

<!--docz:decision:end-->

<!--docz:consequences:start-->
## Consequences

<!--docz:positive:start-->
### Positive

- Digests of different encodings cannot be compared by accident, which one raw digest type makes possible.

<!--docz:positive:end-->

<!--docz:negative:start-->
### Negative

- Changing serialization must invalidate old keys.

<!--docz:negative:end-->

<!--docz:neutral:start-->
### Neutral

- Start with one local format.
- Require known reference vectors before remote sharing.

<!--docz:neutral:end-->
<!--docz:consequences:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- One raw digest type makes accidental comparisons across different encodings possible.
- Supporting arbitrary algorithms immediately adds test cost.

<!--docz:alternatives:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
