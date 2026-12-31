---
id: ADR-0012
title: "Remote execution protocol"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# ADR-0012: Remote execution protocol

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

Target REAPI v2 behind the executor contract after local correctness is established.

<!--docz:summary:end-->

<!--docz:context:start-->
## Context

This decision is one of the twelve open decisions behind [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md). It stays Proposed until its evidence exists. Start with [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md). Record the evidence, reviewer and decision date here before changing status to Accepted.

<!--docz:context:end-->

<!--docz:decision:start-->
## Decision

Target REAPI v2 behind the executor contract after local correctness is established.

### Supporting Data

[INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md) ran on 2026-12-30. It replays actions locally and exercises no remote protocol, so it does not yet bear on this decision. It did show that an exported action names its shell by absolute path, outside its declared inputs, which any remote worker would also need. No reviewer or decision date is recorded yet.

<!--docz:decision:end-->

<!--docz:consequences:start-->
## Consequences

<!--docz:positive:start-->
### Positive

- Avoids the separate interoperability burden a bespoke worker protocol would create.

<!--docz:positive:end-->

<!--docz:negative:start-->
### Negative

- The first demo is less simple than it could be with a bespoke worker protocol.

<!--docz:negative:end-->

<!--docz:neutral:start-->
### Neutral

- Require a reference service test for capabilities, action identity, authenticated access, cancellation and corrupt results.
- Local replay is only a prerequisite.

<!--docz:neutral:end-->
<!--docz:consequences:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- A bespoke worker protocol could simplify the first demo but would create a separate interoperability burden.

<!--docz:alternatives:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
