---
id: DESIGN-0003
title: "Graph state, action cache and artifact storage"
status: Draft
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# DESIGN-0003: Graph state, action cache and artifact storage

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Overview](#overview)
- [Goals and Non-Goals](#goals-and-non-goals)
  - [Goals](#goals)
  - [Non-Goals](#non-goals)
- [Background](#background)
- [Detailed Design](#detailed-design)
  - [Three stores with independent lifetimes](#three-stores-with-independent-lifetimes)
  - [Publication and recovery](#publication-and-recovery)
- [API / Interface Changes](#api--interface-changes)
- [Data Model](#data-model)
  - [Local identity format](#local-identity-format)
- [Testing Strategy](#testing-strategy)
- [Migration / Rollout Plan](#migration--rollout-plan)
- [Open Questions](#open-questions)
  - [1. Which index implementation sits behind the metadata interface?](#1-which-index-implementation-sits-behind-the-metadata-interface)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:overview:start-->
## Overview

Three stores with independent lifetimes hold graph state, action results and artifact bytes. The graph is disposable. A dangling action record is a miss.

<!--docz:overview:end-->

## Goals and Non-Goals

<!--docz:goals:start-->
### Goals

- Give graph state, the action cache and content-addressable storage independent lifetimes and loss recovery.
- Keep cached bytes immutable. Mutating a workspace output must never mutate cached bytes.
- Keep local graph IDs and REAPI wire digests in separate namespaces.
- Never put credentials in an observable key or diagnostic.

<!--docz:goals:end-->

<!--docz:non-goals:start-->
### Non-Goals

- Compatibility of local keys with a remote server. Selecting SHA-256 alone does not provide it.

<!--docz:non-goals:end-->

<!--docz:background:start-->
## Background

_Not covered in the imported source document._

<!--docz:background:end-->

<!--docz:detailed-design:start-->
## Detailed Design

### Three stores with independent lifetimes

| Store | Lookup | Value | Loss recovery |
|---|---|---|---|
| Graph state | Workspace, configuration and node | Read set, dependency edges, result projections | Reanalyze roots |
| Action cache | Versioned action digest | Output manifest, modes, stream references | Reexecute action |
| Content-addressable storage (CAS) | Algorithm, digest and size | Immutable file or directory bytes | Refetch verified bytes or rebuild |

Begin with immutable files and a transactional metadata index behind a narrow interface. Select the index implementation after the crash tests. The graph is disposable. A dangling action record is a miss.

### Publication and recovery

1. Stream each output into a temporary file on the destination filesystem. Validate length and digest. Flush before an atomic install and synchronize directories where durability requires it.
2. Protect in-flight blobs from garbage collection. Commit a manifest only after all referenced bytes are visible. Concurrent writers may share identical blobs. Different results for one key trigger a nondeterminism report.
3. Materialize using isolated copies or copy-on-write clones. Mutating a workspace output must never mutate cached bytes.
4. Collect unreachable blobs after a grace period while respecting active readers. Quarantine invalid data and invalidate affected references. After a crash, replay committed records and sweep abandoned staging files.

<!--docz:detailed-design:end-->

<!--docz:api-changes:start-->
## API / Interface Changes

_Not covered in the imported source document._

<!--docz:api-changes:end-->

<!--docz:data-model:start-->
## Data Model

### Local identity format

Frame every field with a schema version, type and length. Hash ordered argv, logical working directory, sorted environment pairs, toolchain closure, execution platform, normalized input tree, output declarations and result-affecting policy. Preserve empty arguments. Distinguish unset variables from empty strings. Sort paths by a fixed byte ordering. Include executable bits and symlink targets. Reject absolute paths, parent escapes and conflicting normalized names.

For example, changing the order of two include directories must change the key. Moving an identical logical workspace between machines should preserve it when tools do not embed host paths. Otherwise mark the action host-specific. Never put credentials in an observable key or diagnostic.

Local graph IDs and REAPI wire digests have separate namespaces. Selecting SHA-256 alone does not make local keys compatible with a remote server. Construct canonical protocol messages and verify them against a reference client.

<!--docz:data-model:end-->

<!--docz:testing:start-->
## Testing Strategy

Measure restart behavior, eviction under a small quota and corruption recovery in [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md).

<!--docz:testing:end-->

<!--docz:rollout:start-->
## Migration / Rollout Plan

_Not covered in the imported source document._

<!--docz:rollout:end-->

<!--docz:open-questions:start-->
## Open Questions

### 1. Which index implementation sits behind the metadata interface?

Select it after the crash tests in [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md). They have run.

- a. One manifest file per key under a directory lock. INV-0004 passed its recovery matrix with this
- b. The upstream `store_v2`. INV-0004 did not try it, and its on-disk format changed again in Blood 0.0.29
- c. An embedded database

<!--docz:open-questions:end-->

<!--docz:references:start-->
## References

- [ADR-0005](../adr/0005-persistence-boundary.md)
- [ADR-0006](../adr/0006-digest-and-identity-policy.md)
- [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
