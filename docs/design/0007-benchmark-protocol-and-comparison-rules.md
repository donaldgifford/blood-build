---
id: DESIGN-0007
title: "Benchmark protocol and comparison rules"
status: Draft
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# DESIGN-0007: Benchmark protocol and comparison rules

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Overview](#overview)
- [Goals and Non-Goals](#goals-and-non-goals)
  - [Goals](#goals)
  - [Non-Goals](#non-goals)
- [Background](#background)
- [Detailed Design](#detailed-design)
  - [Workloads](#workloads)
  - [Collection](#collection)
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

Measure the cost of orchestration separately from compilation. Compare blood-build with Bazel, Buck2 and Ninja on the same host. Give each tool an equivalent description of the same work. Ninja receives a prepared graph, so report graph generation separately. Exclude unsupported cells instead of substituting a smaller workload.

<!--docz:overview:end-->

## Goals and Non-Goals

<!--docz:goals:start-->
### Goals

- Measure the cost of orchestration separately from compilation.
- Compare blood-build with Bazel, Buck2 and Ninja on the same host, each given an equivalent description of the same work.
- Check the output manifest before accepting a timing. A faster incorrect build fails.
- Publish raw data and limitations before drawing any performance conclusion.

<!--docz:goals:end-->

<!--docz:non-goals:start-->
### Non-Goals

- Substituting a smaller workload for an unsupported cell. Exclude the cell instead.

<!--docz:non-goals:end-->

<!--docz:background:start-->
## Background

_Not covered in the imported source document._

<!--docz:background:end-->

<!--docz:detailed-design:start-->
## Detailed Design

### Workloads

| Scenario | Setup before each sample | Primary measurement |
|---|---|---|
| Fresh local build | Empty project state, stopped server, tools already installed | Wall time and peak memory |
| Cold process, warm disk | Preserve valid cache, stop server | Restart and validation time |
| Warm no-op | Repeat identical request in the supported resident mode | Latency and actions executed |
| Leaf edit | Change one branch with a fixed patch | Affected work and critical path |
| Equivalent output | Edit discarded comment | Downstream actions avoided |
| Shared header | Change a high fan-out input | Scheduler and graph overhead |
| Restore outputs | Remove outputs, retain artifacts | Materialization time and bytes |

Use fixed chain, fan-out, diamond and mixed graphs plus a real C fixture. Freeze compiler flags, dependency archives, worker count, CPU affinity, host power policy, memory limits and storage location. Record OS page-cache conditions separately. Include startup in CLI wall time. Account for resident server memory and child processes across the whole invocation.

### Collection

For each scenario run three untimed warmups, then 30 measured trials in randomized tool order. Restore the scenario preconditions after every warmup and trial. Keep raw samples and report median, p95, range, failed trials, peak RSS and cache outcomes. Use nearest-rank p95. Separate instrumented runs from the main comparison.

On Linux, collect process accounting with GNU time and use a dedicated cgroup for aggregate peaks where possible. Record a [Bazel JSON trace](https://bazel.build/advanced/performance/json-trace-profile) for attribution. Separate analysis, queue, execution, transfer and materialization spans. Concurrent durations overlap.

Check the output manifest before accepting a timing. Report speedup as baseline median divided by candidate median, with absolute milliseconds alongside. A faster incorrect build fails. Publish raw data and limitations before drawing any performance conclusion.

<!--docz:detailed-design:end-->

<!--docz:api-changes:start-->
## API / Interface Changes

_Not covered in the imported source document._

<!--docz:api-changes:end-->

<!--docz:data-model:start-->
## Data Model

Each raw sample is one row with these columns:

```csv
tool,version,commit,host,fixture,scenario,trial,workers,wall_ms,peak_bytes,actions_run,cache_hits,output_digest,exit_code
```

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
- [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md)
- [ADR-0008](../adr/0008-daemon-lifecycle.md)
- [Bazel JSON trace](https://bazel.build/advanced/performance/json-trace-profile)
- [Documentation index](../README.md)

<!--docz:references:end-->
