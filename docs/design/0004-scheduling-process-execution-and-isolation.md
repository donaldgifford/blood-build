---
id: DESIGN-0004
title: "Scheduling, process execution and isolation"
status: Draft
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# DESIGN-0004: Scheduling, process execution and isolation

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Overview](#overview)
- [Goals and Non-Goals](#goals-and-non-goals)
  - [Goals](#goals)
  - [Non-Goals](#non-goals)
- [Background](#background)
- [Detailed Design](#detailed-design)
  - [Scheduling contract](#scheduling-contract)
  - [Local runner](#local-runner)
  - [Future remote path](#future-remote-path)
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

Defines the scheduling contract, the local runner, the gate each execution backend must pass before use, and the future remote path.

<!--docz:overview:end-->

## Goals and Non-Goals

<!--docz:goals:start-->
### Goals

- Reserve CPU and memory before launching and release reservations on every completion path.
- Distinguish tool failure, infrastructure failure, timeout and user cancellation.
- Report time spent waiting for dependencies separately from time spent waiting for resources.
- Fail closed when a workload requires containment and no validated isolation backend is available.

<!--docz:goals:end-->

<!--docz:non-goals:start-->
### Non-Goals

- Containing untrusted code in the local runner. Local execution assumes trusted code.
- MicroVM pooling, until a fresh job is proven unable to observe another job's state.

<!--docz:non-goals:end-->

<!--docz:background:start-->
## Background

_Not covered in the imported source document._

<!--docz:background:end-->

<!--docz:detailed-design:start-->
## Detailed Design

### Scheduling contract

Compute outstanding prerequisite counts. Enqueue zero-count actions, reserve CPU and memory before launching, and release reservations on every completion path. Prefer work on the longest remaining path with a stable ID tie-breaker. Reject a request larger than the total budget. Report time spent waiting for dependencies separately from time spent waiting for resources.

Each executor returns outcome, exit code or signal, captured stream references, staged output manifest and timing. Distinguish tool failure, infrastructure failure, timeout and user cancellation. Retry infrastructure faults only within a bounded policy for repeatable work. A test with external side effects must opt out of replay.

| Backend | Intended role | Gate before use |
|---|---|---|
| Local process | Trusted development fixtures | Clean environment, direct argv and reliable cancellation |
| Linux sandbox | Restricted local builds | Validate mount, network and process isolation on the host |
| Remote worker | Distributed execution | Capability negotiation, authenticated transport, digest and output verification |
| MicroVM | Stronger separation for selected jobs | Measure boot cost, reset isolation, credentials policy and teardown |

### Local runner

Create a private execution root, map declared input paths, set a controlled working directory and pass an explicit environment. Invoke the tool directly. Drain stdout and stderr concurrently with bounded memory. Start a process group, cancel the group, allow a grace interval and escalate if needed. Reap children and clean staging paths before releasing the lease. Reject missing declared outputs even on exit zero.

Local execution assumes trusted code. A process group cannot contain every escaping descendant. For workloads requiring containment, require a validated isolation backend and fail closed if unavailable. Blood effects constrain engine code only. Treat native build definitions as trusted until a restricted evaluator is demonstrated.

### Future remote path

Use the [Remote Execution API](https://github.com/bazelbuild/remote-apis/blob/main/build/bazel/remote/execution/v2/remote_execution.proto) for capability discovery, missing-blob upload, action lookup, execution and retrieval. Propagate cancellation and verify all downloaded paths and bytes. Keep worker credentials outside action inputs. Experiment with MicroVM pooling only after proving a fresh job cannot observe another job's state.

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

_Not covered in the imported source document._

<!--docz:rollout:end-->

<!--docz:open-questions:start-->
## Open Questions

_Not covered in the imported source document._

<!--docz:open-questions:end-->

<!--docz:references:start-->
## References

- [ADR-0007](../adr/0007-worker-scheduling.md)
- [ADR-0011](../adr/0011-native-interoperability.md)
- [ADR-0012](../adr/0012-remote-execution-protocol.md)
- [INV-0005](../investigation/0005-run-and-cancel-native-tools.md)
- [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md)
- [Remote Execution API](https://github.com/bazelbuild/remote-apis/blob/main/build/bazel/remote/execution/v2/remote_execution.proto)
- [Documentation index](../README.md)

<!--docz:references:end-->
