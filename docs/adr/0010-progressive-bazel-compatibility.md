---
id: ADR-0010
title: "Progressive Bazel compatibility"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# ADR-0010: Progressive Bazel compatibility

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

Version compatibility by fixture, platform, Bazel version and feature level. Fail explicitly on unsupported semantics.

<!--docz:summary:end-->

<!--docz:context:start-->
## Context

This decision is one of the twelve open decisions behind [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md). It stays Proposed until its evidence exists. Start with [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md). Record the evidence, reviewer and decision date here before changing status to Accepted.

<!--docz:context:end-->

<!--docz:decision:start-->
## Decision

Version compatibility by fixture, platform, Bazel version and feature level. Fail explicitly on unsupported semantics.

### Supporting Data

[INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md) passed on 2026-12-30 for two genrule actions exported by Bazel 9.2.0. They were replayed in independent execution roots with byte-identical outputs, and a file write action and a tagged genrule were refused by name with a reason. Two inputs had to be supplied by hand: Bazel's `genrule-setup.sh` and the shell. No C action was attempted. No reviewer or decision date is recorded yet.

<!--docz:decision:end-->

<!--docz:consequences:start-->
## Consequences

<!--docz:positive:start-->
### Positive

- Missing analysis, toolchain and runfiles behavior is visible, where a blanket drop-in claim would hide it.
- Staged migration stays possible, which a new DSL alone would prevent.

<!--docz:positive:end-->

<!--docz:negative:start-->
### Negative

- None recorded in the source document.

<!--docz:negative:end-->

<!--docz:neutral:start-->
### Neutral

- Publish failures alongside passes.
- Require a clean independent replay before counting an imported action as supported.

<!--docz:neutral:end-->
<!--docz:consequences:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- A blanket drop-in claim would hide missing analysis, toolchain and runfiles behavior.
- Supporting only a new DSL would prevent staged migration.

<!--docz:alternatives:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
