---
id: IMPL-0001
title: "Phase zero feasibility spikes"
status: Completed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD024 MD025 MD041 -->

# IMPL-0001: Phase zero feasibility spikes

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Objective](#objective)
- [Scope](#scope)
  - [In Scope](#in-scope)
  - [Out of Scope](#out-of-scope)
- [Implementation Phases](#implementation-phases)
  - [Phase 1: Bootstrap](#phase-1-bootstrap)
    - [Tasks](#tasks)
    - [Success Criteria](#success-criteria)
  - [Phase 2: Core consumer](#phase-2-core-consumer)
    - [Tasks](#tasks-1)
    - [Success Criteria](#success-criteria-1)
  - [Phase 3: Incremental graph](#phase-3-incremental-graph)
    - [Tasks](#tasks-2)
    - [Success Criteria](#success-criteria-2)
  - [Phase 4: Persistent state](#phase-4-persistent-state)
    - [Tasks](#tasks-3)
    - [Success Criteria](#success-criteria-3)
  - [Phase 5: Execution](#phase-5-execution)
    - [Tasks](#tasks-4)
    - [Success Criteria](#success-criteria-4)
  - [Phase 6: Scale](#phase-6-scale)
    - [Tasks](#tasks-5)
    - [Success Criteria](#success-criteria-5)
  - [Phase 7: Interoperability](#phase-7-interoperability)
    - [Tasks](#tasks-6)
    - [Success Criteria](#success-criteria-6)
- [File Changes](#file-changes)
- [File Changes](#file-changes-1)
- [Testing Plan](#testing-plan)
  - [Result record](#result-record)
- [Dependencies](#dependencies)
  - [Ordering](#ordering)
  - [Stop conditions](#stop-conditions)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:objective:start-->
## Objective

Run the phase zero feasibility experiments on a Linux workstation in a disposable checkout. Use a single pinned compiler and record intentional changes. The investigation documents contain the test procedures. Commands referencing proposed engine behavior are acceptance requirements for the future harness.

**Implements:** [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)

<!--docz:objective:end-->

<!--docz:scope:start-->
## Scope

<!--docz:in-scope:start-->
### In Scope

- The seven feasibility experiments, [INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md) through [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md).
- A result record for each experiment.

<!--docz:in-scope:end-->

<!--docz:out-of-scope:start-->
### Out of Scope

- Full Starlark, remote execution, untrusted workloads and self-hosting, which [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md) defers until their own gates pass.

<!--docz:out-of-scope:end-->
<!--docz:scope:end-->

## Implementation Phases

The phases follow the order of the experiments. The imported source numbered them spike 00 through spike 06. They are now [INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md) through [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md).

---

<!--docz:phase:start-->
### Phase 1: Bootstrap

Experiment: [INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md). Called spike 00 in the imported source.

<!--docz:tasks:start-->
#### Tasks

- [x] Run [INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md)
- [x] Retain the evidence: toolchain manifest and self-build logs
- [x] Write the result record

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- [INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md) has a verdict of pass, fail or blocked, with a concrete reason

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 2: Core consumer

Experiment: [INV-0002](../investigation/0002-consume-bloodcore-outside-the-compiler.md). Called spike 01 in the imported source.

<!--docz:tasks:start-->
#### Tasks

- [x] Run [INV-0002](../investigation/0002-consume-bloodcore-outside-the-compiler.md)
- [x] Retain the evidence: dependency closure and reuse verdict
- [x] Write the result record

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- [INV-0002](../investigation/0002-consume-bloodcore-outside-the-compiler.md) has a verdict of pass, fail or blocked, with a concrete reason

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 3: Incremental graph

Experiment: [INV-0003](../investigation/0003-build-the-three-action-oracle.md). Called spike 02 in the imported source.

<!--docz:tasks:start-->
#### Tasks

- [x] Run [INV-0003](../investigation/0003-build-the-three-action-oracle.md)
- [x] Retain the evidence: per-edit action trace and clean oracle
- [x] Write the result record

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- [INV-0003](../investigation/0003-build-the-three-action-oracle.md) has a verdict of pass, fail or blocked, with a concrete reason

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 4: Persistent state

Experiment: [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md). Called spike 03 in the imported source.

<!--docz:tasks:start-->
#### Tasks

- [x] Run [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md)
- [x] Retain the evidence: recovery matrix and verified outputs
- [x] Write the result record

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md) has a verdict of pass, fail or blocked, with a concrete reason

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 5: Execution

Experiment: [INV-0005](../investigation/0005-run-and-cancel-native-tools.md). Called spike 04 in the imported source.

<!--docz:tasks:start-->
#### Tasks

- [x] Run [INV-0005](../investigation/0005-run-and-cancel-native-tools.md)
- [x] Retain the evidence: process lifecycle and cleanup evidence
- [x] Write the result record

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- [INV-0005](../investigation/0005-run-and-cancel-native-tools.md) has a verdict of pass, fail or blocked, with a concrete reason

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 6: Scale

Experiment: [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md). Called spike 05 in the imported source.

<!--docz:tasks:start-->
#### Tasks

- [x] Run [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md)
- [x] Retain the evidence: raw timings, peak memory and graph seeds
- [x] Write the result record

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md) has a verdict of pass, fail or blocked, with a concrete reason

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 7: Interoperability

Experiment: [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md). Called spike 06 in the imported source.

<!--docz:tasks:start-->
#### Tasks

- [x] Run [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md)
- [x] Retain the evidence: export, mapping, unsupported cases and output diff
- [x] Write the result record

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md) has a verdict of pass, fail or blocked, with a concrete reason

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:file-changes:start-->
## File Changes

## File Changes

| File | Action | Description |
| ---- | ------ | ----------- |
| `spikes/lib.sh` | Add | Helpers shared by the runners: the pinned checkout, the verified seed, timed steps and the `RESULT` line |
| `spikes/inv-000N/run.sh` | Add | One runner per experiment. Each works outside the repository and prints `RESULT INV-000N PASS`, `FAIL` or `BLOCKED` |
| `spikes/inv-000N/` | Add | The Blood packages and fixtures each experiment builds |
| `spikes/inv-000N/results/` | Add | The small evidence kept for each run. Raw logs stay outside the repository |
| `docs/investigation/0001` to `0007` | Modify | The result record of each experiment |
| `docs/adr/0001` to `0012` | Modify | Supporting data. Every ADR stays Proposed |

<!--docz:file-changes:end-->

<!--docz:testing:start-->
## Testing Plan

### Result record

For each spike record date, operator, host, upstream SHA, compiler version, local commit, commands, fixture digest, expected and observed outcomes, raw log location, verdict and affected ADRs. Use pass, fail or blocked with a concrete reason. No spike has been run as part of the imported documentation package.

<!--docz:testing:end-->

<!--docz:dependencies:start-->
## Dependencies

### Ordering

After [INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md), the runner experiment ([INV-0005](../investigation/0005-run-and-cancel-native-tools.md)) can proceed independently of the core audit ([INV-0002](../investigation/0002-consume-bloodcore-outside-the-compiler.md)). Use a fake executor for [INV-0003](../investigation/0003-build-the-three-action-oracle.md). Start [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md) after [INV-0003](../investigation/0003-build-the-three-action-oracle.md) supplies a deterministic oracle. Run [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md) on the graph alone and then with real execution. Combine [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md) and [INV-0005](../investigation/0005-run-and-cancel-native-tools.md) before replaying Bazel actions in [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md).

### Stop conditions

If core reuse fails, record the smallest incompatible type and continue with a local representation. If a warm result differs from a clean result, pause optimization and reduce the case to a regression fixture. If replay requires unknown inputs, narrow the supported subset explicitly.

<!--docz:dependencies:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [IMPL-0002](0002-milestones-and-release-gates.md)
- [INV-0008](../investigation/0008-blood-compiler-and-core-package-assessment.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
