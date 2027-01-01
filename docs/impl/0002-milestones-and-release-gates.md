---
id: IMPL-0002
title: "Milestones and release gates"
status: In Progress
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD024 MD025 MD041 -->

# IMPL-0002: Milestones and release gates

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Objective](#objective)
  - [Priorities](#priorities)
- [Scope](#scope)
  - [In Scope](#in-scope)
  - [Out of Scope](#out-of-scope)
- [Implementation Phases](#implementation-phases)
  - [Phase 1: M0 · Feasibility](#phase-1-m0--feasibility)
    - [Tasks](#tasks)
    - [Success Criteria](#success-criteria)
  - [Phase 2: M1 · Local engine](#phase-2-m1--local-engine)
    - [Tasks](#tasks-1)
    - [Success Criteria](#success-criteria-1)
  - [Phase 3: M2 · Native frontend](#phase-3-m2--native-frontend)
    - [Tasks](#tasks-2)
    - [Success Criteria](#success-criteria-2)
  - [Phase 4: M3 · Bazel subset](#phase-4-m3--bazel-subset)
    - [Tasks](#tasks-3)
    - [Success Criteria](#success-criteria-3)
  - [Phase 5: M4 · Rule ecosystem](#phase-5-m4--rule-ecosystem)
    - [Tasks](#tasks-4)
    - [Success Criteria](#success-criteria-4)
  - [Phase 6: M5 · Distributed builds](#phase-6-m5--distributed-builds)
    - [Tasks](#tasks-5)
    - [Success Criteria](#success-criteria-5)
  - [Phase 7: M6 · Self-build](#phase-7-m6--self-build)
    - [Tasks](#tasks-6)
    - [Success Criteria](#success-criteria-6)
- [File Changes](#file-changes)
- [Testing Plan](#testing-plan)
- [Dependencies](#dependencies)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:objective:start-->
## Objective

Deliver blood-build through seven milestones, each with a user-visible demonstration and an exit condition.

**Implements:** [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)

### Priorities

Ship useful local behavior after M1. Measure the effect of a daemon before adding one. Revisit native syntax after two frontends exercise the action contract. Gate sandbox and MicroVM experiments separately from compiler compatibility. A local release must clearly state whether it accepts only trusted workspaces.

<!--docz:objective:end-->

<!--docz:scope:start-->
## Scope

<!--docz:in-scope:start-->
### In Scope

- Milestones M0 through M6 and their release gates.

<!--docz:in-scope:end-->

<!--docz:out-of-scope:start-->
### Out of Scope

- Sandbox and MicroVM experiments, which are gated separately from compiler compatibility.
- A daemon, until its effect has been measured ([ADR-0008](../adr/0008-daemon-lifecycle.md)).

<!--docz:out-of-scope:end-->
<!--docz:scope:end-->

## Implementation Phases

Each phase is one milestone. A milestone is complete when its demonstration works and its exit condition is met.

---

<!--docz:phase:start-->
### Phase 1: M0 · Feasibility

User-visible demonstration: Rebuild Blood and evaluate an independent core consumer.

<!--docz:tasks:start-->
#### Tasks

- [x] Rebuild Blood and evaluate an independent core consumer
- [x] Publish supported hosts, known exclusions, a clean reproduction recipe and benchmark conditions: [spikes/README.md](../../spikes/README.md)

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- All seven spike reports ([INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md) through [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md)) have verdicts and named blockers

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 2: M1 · Local engine

User-visible demonstration: Build a generator, C object and executable from a manifest.

<!--docz:tasks:start-->
#### Tasks

- [x] Build a generator, C object and executable from a manifest. Planned in [IMPL-0003](0003-m1-local-engine.md) Done on Linux x86-64: `bb build` over `fixtures/hello/bb.json`
- [x] Publish supported hosts, known exclusions, a clean reproduction recipe and benchmark conditions: [tests/m1/README.md](../../tests/m1/README.md)

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- Clean parity, no-op, relocation, cancellation and recovery tests pass *(on Linux x86-64 by hand, 2027-01-01: [tests/m1/results/m1.tsv](../../tests/m1/results/m1.tsv). On `ubuntu-latest` and on macOS arm64 in CI: [the first CI run](https://github.com/donaldgifford/blood-build/actions/runs/53191733693), 2027-01-01, at commit `15ce952`)*

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 3: M2 · Native frontend

User-visible demonstration: Request a mixed Blood and C target by label.

<!--docz:tasks:start-->
#### Tasks

- [ ] Request a mixed Blood and C target by label
- [ ] Publish supported hosts, known exclusions, a clean reproduction recipe and benchmark conditions

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- Resolve locked tools, report invalidation reasons and rebuild after restart

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 4: M3 · Bazel subset

User-visible demonstration: Replay supported exports and load literal BUILD fixtures.

<!--docz:tasks:start-->
#### Tasks

- [ ] Replay supported exports and load literal BUILD fixtures
- [ ] Publish supported hosts, known exclusions, a clean reproduction recipe and benchmark conditions

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- Publish a versioned support matrix with expected failures

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 5: M4 · Rule ecosystem

User-visible demonstration: Evaluate selected external rules and configured targets.

<!--docz:tasks:start-->
#### Tasks

- [ ] Evaluate selected external rules and configured targets
- [ ] Publish supported hosts, known exclusions, a clean reproduction recipe and benchmark conditions

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- Differential tests pass on pinned repositories without invoking Bazel for supported analysis

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 6: M5 · Distributed builds

User-visible demonstration: Restore artifacts and execute against a test REAPI service.

<!--docz:tasks:start-->
#### Tasks

- [ ] Restore artifacts and execute against a test REAPI service
- [ ] Publish supported hosts, known exclusions, a clean reproduction recipe and benchmark conditions

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- Digest, cancellation, failure recovery and trust-boundary tests pass

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 7: M6 · Self-build

User-visible demonstration: Build the engine with a previously built engine.

<!--docz:tasks:start-->
#### Tasks

- [ ] Build the engine with a previously built engine
- [ ] Publish supported hosts, known exclusions, a clean reproduction recipe and benchmark conditions

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- Reproduce the release from pinned inputs and document the independent bootstrap path

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:file-changes:start-->
## File Changes

| File | Action | Description |
| ---- | ------ | ----------- |
| None listed in the imported source document | | |

<!--docz:file-changes:end-->

<!--docz:testing:start-->
## Testing Plan

For every milestone publish supported hosts, known exclusions, a clean reproduction recipe and benchmark conditions. Benchmark conditions follow [DESIGN-0007](../design/0007-benchmark-protocol-and-comparison-rules.md).

<!--docz:testing:end-->

<!--docz:dependencies:start-->
## Dependencies

Promote proposed ADRs individually when evidence lands. Preserve superseded decisions with a link to their replacements. M0 depends on [IMPL-0001](0001-phase-zero-feasibility-spikes.md).

<!--docz:dependencies:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [IMPL-0001](0001-phase-zero-feasibility-spikes.md)
- [DESIGN-0005](../design/0005-bazel-compatibility-and-differential-testing.md)
- [DESIGN-0007](../design/0007-benchmark-protocol-and-comparison-rules.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
