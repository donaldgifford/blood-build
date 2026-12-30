---
id: DESIGN-0001
title: "Build engine and ownership boundaries"
status: Draft
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# DESIGN-0001: Build engine and ownership boundaries

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Overview](#overview)
- [Goals and Non-Goals](#goals-and-non-goals)
  - [Goals](#goals)
  - [Non-Goals](#non-goals)
- [Background](#background)
- [Detailed Design](#detailed-design)
  - [Contracts](#contracts)
  - [Example lifecycle](#example-lifecycle)
- [API / Interface Changes](#api--interface-changes)
- [Data Model](#data-model)
- [Testing Strategy](#testing-strategy)
- [Migration / Rollout Plan](#migration--rollout-plan)
- [Open Questions](#open-questions)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:overview:start-->
## Overview

**Proposed interfaces.** One invocation owns a consistent workspace view and cancellation scope. A later daemon may retain immutable plans between invocations.

<!--docz:overview:end-->

## Goals and Non-Goals

<!--docz:goals:start-->
### Goals

- Give one invocation a consistent workspace view and cancellation scope.
- State what each owner consumes, produces and rejects.
- Let multiple configured targets share one identical action.

<!--docz:goals:end-->

<!--docz:non-goals:start-->
### Non-Goals

- A daemon. A later one may retain immutable plans between invocations ([ADR-0008](../adr/0008-daemon-lifecycle.md)).

<!--docz:non-goals:end-->

<!--docz:background:start-->
## Background

_Not covered in the imported source document._

<!--docz:background:end-->

<!--docz:detailed-design:start-->
## Detailed Design

```mermaid
flowchart TD
    CLI["CLI or daemon"] --> View["Workspace snapshot"]
    View --> Native["Native rules"]
    View --> Import["Bazel subset"]
    Native --> Plan["Validated action graph"]
    Import --> Plan
    Plan --> Eval["Incremental evaluator"]
    Eval --> Cache{"Verified result available?"}
    Cache -->|Yes| Out["Materialize outputs"]
    Cache -->|No| Queue["Ready queue"]
    Queue --> Run["Selected executor"]
    Run --> Store["Verify and commit result"]
    Store --> Out
```

### Contracts

| Owner | Consumes | Produces | Rejects |
|---|---|---|---|
| Workspace | Root, configuration, toolchain lock | Snapshot and tracked reads | Ambiguous paths or changes during capture |
| Frontend | Label and tracked observations | Configured targets, typed providers | Unsupported rule semantics |
| Planner | Target closure | Actions and source or generated artifacts | Cycles, duplicate writers, escaping paths |
| Evaluator | Plan and prior evidence | Hits, misses and dependency reasons | Stale observations |
| Scheduler | Ready actions and resource limits | Leases and completion events | Impossible resource requests |
| Executor | Immutable action and input tree | Exit status, streams, staged outputs | Missing capabilities or undeclared results |
| Storage | Verified staged bytes | Immutable digests and committed manifests | Corrupt or incomplete records |

### Example lifecycle

A generator reads a schema and emits a header. Compilation consumes that header and a source file. Linking consumes the object. A schema comment changes the generator key. If the header bytes and mode stay equal, the compiler and linker retain their results. A toolchain change invalidates each action that uses that toolchain.

On failure, stop dependent actions, collect logs, and preserve previous committed results under their old keys. Mark the requested build failed even when old files remain on disk. Reject stale publication if a live input changed during execution. Record invocation ID, action ID, wait time, run time, cache outcome and reason for each transition.

<!--docz:detailed-design:end-->

<!--docz:api-changes:start-->
## API / Interface Changes

_Not covered in the imported source document._

<!--docz:api-changes:end-->

<!--docz:data-model:start-->
## Data Model

An action declares a stable logical ID, ordered argument vector, relative working directory, environment allowlist, input mappings, expected outputs, toolchain, execution platform and policy. The logical ID groups explanations across edits. The content key controls reuse. Multiple configured targets can share one identical action.

<!--docz:data-model:end-->

<!--docz:testing:start-->
## Testing Strategy

_Not covered in the imported source document._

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

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [DESIGN-0002](0002-incremental-computation-and-dependency-tracking.md)
- [DESIGN-0003](0003-graph-state-action-cache-and-artifact-storage.md)
- [DESIGN-0004](0004-scheduling-process-execution-and-isolation.md)
- [DESIGN-0005](0005-bazel-compatibility-and-differential-testing.md)
- [DESIGN-0006](0006-repository-layout-and-dependency-rules.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
