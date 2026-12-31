---
id: ADR-0009
title: "Build definition languages"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# ADR-0009: Build definition languages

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

Lower native definitions and a supported Starlark subset to the same validated action model.

<!--docz:summary:end-->

<!--docz:context:start-->
## Context

This decision is one of the twelve open decisions behind [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md). It stays Proposed until its evidence exists. Start with [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md). Record the evidence, reviewer and decision date here before changing status to Accepted.

<!--docz:context:end-->

<!--docz:decision:start-->
## Decision

Lower native definitions and a supported Starlark subset to the same validated action model.

### Supporting Data

[INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md) ran on 2026-12-30. It replays actions that Bazel has already analyzed. It evaluates no build definition language, so it does not yet bear on this decision. No reviewer or decision date is recorded yet.

<!--docz:decision:end-->

<!--docz:consequences:start-->
## Consequences

<!--docz:positive:start-->
### Positive

- Native experiments are not delayed, as they would be with Starlark alone.
- Equivalent rules cannot diverge, as they would with separate execution engines.

<!--docz:positive:end-->

<!--docz:negative:start-->
### Negative

- Native evaluation is restricted to trusted projects until isolation exists.

<!--docz:negative:end-->

<!--docz:neutral:start-->
### Neutral

- Prototype a manifest first.
- Require equal normalized actions for equivalent fixtures.

<!--docz:neutral:end-->
<!--docz:consequences:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- Starlark alone would delay native experiments.
- Separate execution engines would make equivalent rules diverge.

<!--docz:alternatives:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
