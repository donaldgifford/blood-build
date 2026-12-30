---
id: DESIGN-0005
title: "Bazel compatibility and differential testing"
status: Draft
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# DESIGN-0005: Bazel compatibility and differential testing

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Overview](#overview)
- [Goals and Non-Goals](#goals-and-non-goals)
  - [Goals](#goals)
  - [Non-Goals](#non-goals)
- [Background](#background)
- [Detailed Design](#detailed-design)
  - [Progression](#progression)
  - [Import boundary](#import-boundary)
- [API / Interface Changes](#api--interface-changes)
- [Data Model](#data-model)
- [Testing Strategy](#testing-strategy)
  - [Differential oracle](#differential-oracle)
- [Migration / Rollout Plan](#migration--rollout-plan)
- [Open Questions](#open-questions)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:overview:start-->
## Overview

**Compatibility is fixture-specific.** Publish a matrix keyed by Bazel version, platform, rule set and supported features. The first importer still needs Bazel to perform analysis. Native execution of an export does not demonstrate a JVM-free frontend.

<!--docz:overview:end-->

## Goals and Non-Goals

<!--docz:goals:start-->
### Goals

- Publish a compatibility matrix keyed by Bazel version, platform, rule set and supported features.
- Never silently drop an action required by a requested target.
- Track every unsupported feature with a minimal fixture and explicit error.
- Have native rules and Starlark produce the same internal action contract for equivalent work.

<!--docz:goals:end-->

<!--docz:non-goals:start-->
### Non-Goals

- A JVM-free frontend in the first importer. It still needs Bazel to perform analysis.

<!--docz:non-goals:end-->

<!--docz:background:start-->
## Background

_Not covered in the imported source document._

<!--docz:background:end-->

<!--docz:detailed-design:start-->
## Detailed Design

### Progression

| Level | Input | Evidence required |
|---|---|---|
| 0 | Handwritten action manifest | Clean and warm fixture results match |
| 1 | [aquery](https://bazel.build/query/aquery) JSON export | Reproduce selected actions with explicit execution context |
| 2 | Literal BUILD targets | Parse labels, packages, visibility and a narrow rule set without Bazel |
| 3 | Starlark extensions | Match load behavior, providers, rule context, depsets and failure diagnostics |
| 4 | Configured builds | Exercise platforms, select, toolchain resolution, transitions, module mappings and aspects |
| 5 | Real repositories | Pin external rules and compare target closure, builds, tests and failures across revisions |

### Import boundary

Resolve artifact IDs, path fragments, nested input sets, command arguments, environments and output ownership. Preserve argument ordering. Map external repository paths into an isolated root. Require separately supplied tools and inputs. Reject unsupported tree artifacts, runfiles, parameter files, dynamically discovered inputs or execution requirements until each has a tested mapping. Never silently drop an action required by a requested target.

<!--docz:detailed-design:end-->

<!--docz:api-changes:start-->
## API / Interface Changes

_Not covered in the imported source document._

<!--docz:api-changes:end-->

<!--docz:data-model:start-->
## Data Model

_Not covered in the imported source document._

<!--docz:data-model:end-->

<!--docz:testing:start-->
## Testing Strategy

### Differential oracle

Build a pinned fixture with Bazel, capture the export and record tool versions. Replay in a separate clean root with no access to Bazel outputs. Compare relative paths, modes, deterministic bytes, exit codes and test behavior. For path-sensitive binaries retain raw hashes and document any semantic comparison separately. Run an edit, deletion, failed command and restart in both engines.

Grow from deterministic text generation to C compile and link, Go, generated sources, tests and a custom Blood rule. Track every unsupported feature with a minimal fixture and explicit error. Native rules and Starlark must produce the same internal action contract for equivalent work.

<!--docz:testing:end-->

<!--docz:rollout:start-->
## Migration / Rollout Plan

_Not covered in the imported source document._

<!--docz:rollout:end-->

<!--docz:open-questions:start-->
## Open Questions

_Not covered in the imported source document._

<!--docz:open-questions:end-->

<!--docz:references:start-->
## References

- [ADR-0009](../adr/0009-build-definition-languages.md)
- [ADR-0010](../adr/0010-progressive-bazel-compatibility.md)
- [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md)
- [aquery](https://bazel.build/query/aquery)
- [Documentation index](../README.md)

<!--docz:references:end-->
