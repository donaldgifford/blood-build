---
id: DESIGN-0002
title: "Incremental computation and dependency tracking"
status: Draft
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# DESIGN-0002: Incremental computation and dependency tracking

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Overview](#overview)
- [Goals and Non-Goals](#goals-and-non-goals)
  - [Goals](#goals)
  - [Non-Goals](#non-goals)
- [Background](#background)
- [Detailed Design](#detailed-design)
  - [Evaluation protocol](#evaluation-protocol)
  - [Dynamic inputs](#dynamic-inputs)
- [API / Interface Changes](#api--interface-changes)
  - [Diagnostic contract](#diagnostic-contract)
- [Data Model](#data-model)
- [Testing Strategy](#testing-strategy)
- [Migration / Rollout Plan](#migration--rollout-plan)
- [Open Questions](#open-questions)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:overview:start-->
## Overview

Separate the configuration graph from the execution graph. A label plus configuration identifies analysis work. Ordered commands and observed inputs identify executable work.

<!--docz:overview:end-->

## Goals and Non-Goals

<!--docz:goals:start-->
### Goals

- Separate the configuration graph from the execution graph.
- Validate before executing. A dirty marker requests validation and does not force execution.
- Keep a dependent valid when the projection it observes is unchanged, even if its producer ran.
- Let a user distinguish revalidation, execution and materialization.

<!--docz:goals:end-->

<!--docz:non-goals:start-->
### Non-Goals

- None stated in the imported source document.

<!--docz:non-goals:end-->

<!--docz:background:start-->
## Background

Use [Skyframe](https://bazel.build/reference/skyframe) as a behavioral reference.

<!--docz:background:end-->

<!--docz:detailed-design:start-->
## Detailed Design

### Evaluation protocol

1. Resolve the requested roots against a pinned snapshot. Detect cycles using the active dependency path and return that path in diagnostics.
2. Retrieve prior observations by logical node ID and evaluator version. Validate file content, missing paths, directory listings, selected environment values and dependent output projections.
3. On a changed observation, recompute the node with a fresh recorder. Replace old edges only after successful evaluation. Remove dependencies that the new branch no longer reads.
4. Compare each exported value with its previous digest. A dependent observing an unchanged projection can stay valid even if its producer ran.
5. Verify the referenced artifacts exist before returning a hit. Re-materialize deleted outputs when possible. If evidence is incomplete, rebuild conservatively.

A dirty marker requests validation. It does not force execution. Share in-flight evaluations of the same key. A failed or cancelled computation must release waiters without publishing a success.

### Dynamic inputs

An optional config file contributes an absence observation when missing. Creation must invalidate its consumer. A glob observes sorted matching entries and relevant directory membership. Preserve argument order even when observation order is normalized.

For tools that discover inputs, start with a declared conservative input tree. Narrow it only after proving complete discovery, including new higher-priority include candidates. Never trust last run's dependency file as the sole evidence for a hit.

<!--docz:detailed-design:end-->

<!--docz:api-changes:start-->
## API / Interface Changes

### Diagnostic contract

Explain the first invalidated edge and its downstream impact. For example, report that the schema digest changed, the generator ran, and the header digest matched. A user should be able to distinguish revalidation, execution and materialization.

<!--docz:api-changes:end-->

<!--docz:data-model:start-->
## Data Model

_Not covered in the imported source document._

<!--docz:data-model:end-->

<!--docz:testing:start-->
## Testing Strategy

Use the three-action fixture in [INV-0003](../investigation/0003-build-the-three-action-oracle.md) as the regression oracle.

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

- [ADR-0004](../adr/0004-incremental-evaluator.md)
- [INV-0003](../investigation/0003-build-the-three-action-oracle.md)
- [Skyframe](https://bazel.build/reference/skyframe)
- [Documentation index](../README.md)

<!--docz:references:end-->
