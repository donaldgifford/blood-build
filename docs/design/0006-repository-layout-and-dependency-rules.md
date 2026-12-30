---
id: DESIGN-0006
title: "Repository layout and dependency rules"
status: Draft
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# DESIGN-0006: Repository layout and dependency rules

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Overview](#overview)
- [Goals and Non-Goals](#goals-and-non-goals)
  - [Goals](#goals)
  - [Non-Goals](#non-goals)
- [Background](#background)
- [Detailed Design](#detailed-design)
  - [Proposed layout](#proposed-layout)
  - [Dependency direction](#dependency-direction)
- [API / Interface Changes](#api--interface-changes)
- [Data Model](#data-model)
- [Testing Strategy](#testing-strategy)
- [Migration / Rollout Plan](#migration--rollout-plan)
  - [First change set](#first-change-set)
- [Open Questions](#open-questions)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:overview:start-->
## Overview

The imported archive populates documentation only. Create these implementation paths as their first consumers arrive. The root workspace manifest should declare actual packages and avoid accidental discovery of fixtures.

<!--docz:overview:end-->

## Goals and Non-Goals

<!--docz:goals:start-->
### Goals

- Create each implementation path when its first consumer arrives.
- Keep core graph code free of parser, daemon and process runner imports.
- Terminate vendor-specific types at adapter boundaries.
- Keep generated binaries, workspace stores, downloaded toolchains and benchmark traces outside source control.

<!--docz:goals:end-->

<!--docz:non-goals:start-->
### Non-Goals

- Extracting a package into another repository. Do that only after a second consumer demonstrates an independent release need.

<!--docz:non-goals:end-->

<!--docz:background:start-->
## Background

_Not covered in the imported source document._

<!--docz:background:end-->

<!--docz:detailed-design:start-->
## Detailed Design

### Proposed layout

| Proposed path | Responsibility |
|---|---|
| `cmd/bb/` | Argument parsing, exit status, output rendering |
| `pkg/workspace/` | Path identity, configuration and immutable input view |
| `pkg/graph/` and `pkg/query/` | Node identity, dependency evaluation and change pruning |
| `pkg/cache/` and `pkg/cas/` | Result index and immutable artifact storage |
| `pkg/scheduler/` and `pkg/executor/` | Resource admission, execution contracts and outcomes |
| `internal/upstream/` | Blood package adapter and version-specific conversions |
| `internal/platform/` | OS-specific process, filesystem and isolation calls |
| `internal/daemon/` | Optional service lifecycle and invocation coordination |
| `frontend/blood/` | Proposed native definitions |
| `frontend/bazel/` and `frontend/starlark/` | Importer, dialect and rule APIs |
| `spikes/`, `fixtures/`, `benchmarks/` | Experimental consumers, fixed test inputs and measurement harnesses |

### Dependency direction

Frontends depend on the planner's value types. Core graph code accepts observations and returns decisions without importing a parser, daemon or process runner. The scheduler accepts an executor contract. Platform packages implement it. The CLI composes concrete adapters. Vendor-specific types terminate at adapter boundaries.

Keep generated binaries, workspace stores, downloaded toolchains and benchmark traces outside source control. Commit fixture recipes, expected output manifests and small machine-readable result summaries. Pin third-party revisions and carry their license notices when copying source.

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

_Not covered in the imported source document._

<!--docz:testing:end-->

<!--docz:rollout:start-->
## Migration / Rollout Plan

### First change set

Add a toolchain record, a reproducible bootstrap log and an isolated core consumer. Follow with a deterministic fake executor and three-action graph tests. Introduce disk persistence after the in-memory oracle passes. Extract a package into another repository only after a second consumer demonstrates an independent release need.

<!--docz:rollout:end-->

<!--docz:open-questions:start-->
## Open Questions

_Not covered in the imported source document._

<!--docz:open-questions:end-->

<!--docz:references:start-->
## References

- [DESIGN-0001](0001-build-engine-and-ownership-boundaries.md)
- [INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md)
- [INV-0002](../investigation/0002-consume-bloodcore-outside-the-compiler.md)
- [INV-0003](../investigation/0003-build-the-three-action-oracle.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
