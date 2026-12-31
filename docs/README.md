# blood-build

Design and feasibility plan for a native build engine written in Blood. The first proof is a three-action graph that gives the same answer after edits, failures and process restarts as a clean build.

**Status · Proposal.** The source assessment is pinned to an upstream revision. All twelve ADRs are open. This package contains documentation and experiment recipes. No engine, benchmark results or completed feasibility runs are included.

Start with [RFC-0001](rfc/0001-a-native-polyglot-build-system-in-blood.md), then read the source review in [INV-0008](investigation/0008-blood-compiler-and-core-package-assessment.md) and follow the phase zero plan in [IMPL-0001](impl/0001-phase-zero-feasibility-spikes.md). Use disposable checkouts for the commands. The source layout in [DESIGN-0006](design/0006-repository-layout-and-dependency-rules.md) is prospective.

These documents are managed with [docz](https://github.com/donaldgifford/docz). Each type's directory has a generated index: [RFCs](rfc/README.md), [ADRs](adr/README.md), [design documents](design/README.md), [implementation plans](impl/README.md) and [investigations](investigation/README.md).

## Proposal

- [RFC-0001 · A native polyglot build system in Blood](rfc/0001-a-native-polyglot-build-system-in-blood.md)

## Research

- [INV-0008 · Blood compiler and core package assessment](investigation/0008-blood-compiler-and-core-package-assessment.md)

## Design documents

- [DESIGN-0001 · Build engine and ownership boundaries](design/0001-build-engine-and-ownership-boundaries.md)
- [DESIGN-0002 · Incremental computation and dependency tracking](design/0002-incremental-computation-and-dependency-tracking.md)
- [DESIGN-0003 · Graph state, action cache and artifact storage](design/0003-graph-state-action-cache-and-artifact-storage.md)
- [DESIGN-0004 · Scheduling, process execution and isolation](design/0004-scheduling-process-execution-and-isolation.md)
- [DESIGN-0005 · Bazel compatibility and differential testing](design/0005-bazel-compatibility-and-differential-testing.md)
- [DESIGN-0006 · Repository layout and dependency rules](design/0006-repository-layout-and-dependency-rules.md)

## Delivery and measurement

- [IMPL-0001 · Phase zero feasibility spikes](impl/0001-phase-zero-feasibility-spikes.md)
- [DESIGN-0007 · Benchmark protocol and comparison rules](design/0007-benchmark-protocol-and-comparison-rules.md)
- [IMPL-0002 · Milestones and release gates](impl/0002-milestones-and-release-gates.md)
- [IMPL-0003 · M1 local engine](impl/0003-m1-local-engine.md)

## Feasibility experiments

The spikes were numbered 00 through 06 before the move to docz. Spike NN is now the investigation numbered NN + 1.

- [INV-0001 · Reproduce the compiler toolchain](investigation/0001-reproduce-the-compiler-toolchain.md) (spike 00)
- [INV-0002 · Consume blood_core outside the compiler](investigation/0002-consume-bloodcore-outside-the-compiler.md) (spike 01)
- [INV-0003 · Build the three-action oracle](investigation/0003-build-the-three-action-oracle.md) (spike 02)
- [INV-0004 · Recover a persistent build after interruption](investigation/0004-recover-a-persistent-build-after-interruption.md) (spike 03)
- [INV-0005 · Run and cancel native tools](investigation/0005-run-and-cancel-native-tools.md) (spike 04)
- [INV-0006 · Measure graph and scheduler scaling](investigation/0006-measure-graph-and-scheduler-scaling.md) (spike 05)
- [INV-0007 · Replay a bounded Bazel action graph](investigation/0007-replay-a-bounded-bazel-action-graph.md) (spike 06)

## Architecture decisions

- [ADR-0001 · Implementation language](adr/0001-implementation-language.md)
- [ADR-0002 · Upstream version policy](adr/0002-upstream-version-policy.md)
- [ADR-0003 · Core package consumption](adr/0003-core-package-consumption.md)
- [ADR-0004 · Incremental evaluator](adr/0004-incremental-evaluator.md)
- [ADR-0005 · Persistence boundary](adr/0005-persistence-boundary.md)
- [ADR-0006 · Digest and identity policy](adr/0006-digest-and-identity-policy.md)
- [ADR-0007 · Worker scheduling](adr/0007-worker-scheduling.md)
- [ADR-0008 · Daemon lifecycle](adr/0008-daemon-lifecycle.md)
- [ADR-0009 · Build definition languages](adr/0009-build-definition-languages.md)
- [ADR-0010 · Progressive Bazel compatibility](adr/0010-progressive-bazel-compatibility.md)
- [ADR-0011 · Native interoperability](adr/0011-native-interoperability.md)
- [ADR-0012 · Remote execution protocol](adr/0012-remote-execution-protocol.md)
