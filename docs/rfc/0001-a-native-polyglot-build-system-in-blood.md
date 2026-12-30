---
id: RFC-0001
title: "A native polyglot build system in Blood"
status: Proposed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# RFC-0001: A native polyglot build system in Blood

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Summary](#summary)
- [Problem Statement](#problem-statement)
  - [Supporting Data](#supporting-data)
- [Proposed Solution](#proposed-solution)
  - [First release contract](#first-release-contract)
  - [Scope and tradeoffs](#scope-and-tradeoffs)
- [Alternatives Considered](#alternatives-considered)
- [Risks and Mitigations](#risks-and-mitigations)
- [Success Criteria](#success-criteria)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:summary:start-->
## Summary

Design and feasibility plan for a native build engine written in Blood, under the working name blood-build and targeting Linux x86-64 first. The first proof is a three-action graph that gives the same answer after edits, failures and process restarts as a clean build.

This is a proposal. All twelve ADRs are open. No engine, benchmark results or completed feasibility runs exist yet.

<!--docz:summary:end-->

<!--docz:problem:start-->
## Problem Statement

Developers should be able to build a small mixed-language repository from a fresh checkout, change one input, and learn precisely why each command ran or was skipped. The build engine should run without a JVM. Targets may still require Java or other host tools.

### Supporting Data

None yet. The source assessment in [INV-0008](../investigation/0008-blood-compiler-and-core-package-assessment.md) is pinned to an upstream revision and implies no compiler run, compatibility test or performance result.

<!--docz:problem:end-->

<!--docz:proposal:start-->
## Proposed Solution

### First release contract

For a declared set of deterministic tools and inputs, a warm build must produce the same output paths, bytes and executable bits as a clean build. This holds across process restarts, workspace relocation and deletion of local outputs. Incorrect reuse blocks release regardless of speed.

Start with one process per invocation. A minimal fixture reader supplies actions until the native frontend exists. A developer requests a label such as `//demo:hello`. The planner resolves tools and inputs, the executor runs missing work, and the CLI reports the resulting artifact and why it ran. A proposed `bb explain //demo:hello` compares the previous and current observations without printing secrets. These commands describe product intent.

### Scope and tradeoffs

1. Keep Blood's own compiler in charge of compiling Blood. Give the outer build graph responsibility for dependencies between tools, generated files and packages.
2. Share one action model across native and Bazel frontends. A frontend may reject a target if it cannot represent all required semantics.
3. Keep local execution useful without a network, background service or cluster. Later executors consume the same action contract.
4. Measure cold launch, warm analysis, memory and end-to-end builds separately. JVM removal alone provides no performance guarantee.

<!--docz:proposal:end-->

<!--docz:alternatives:start-->
## Alternatives Considered

- **Extend Bazel.** This would preserve its rules but retain its server dependency.
- **A command runner alone.** This would leave invalidation and toolchain identity to every caller.
- **A complete Bazel rewrite up front.** This would defer the first correctness test until after substantial language work.

<!--docz:alternatives:end-->

<!--docz:risks:start-->
## Risks and Mitigations

The source document names these risks in its text. It does not rate impact or likelihood.

| Risk | Impact | Likelihood | Mitigation |
| ---- | ------ | ---------- | ---------- |
| A warm build reuses a result incorrectly | Blocks release regardless of speed | Not assessed | Compare every warm result with a clean build ([INV-0003](../investigation/0003-build-the-three-action-oracle.md), [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md)) |
| The blood_core reuse experiment fails | The engine cannot consume the upstream package unchanged | Not assessed | Proceed with an independent adapter after recording the reason ([INV-0002](../investigation/0002-consume-bloodcore-outside-the-compiler.md), [ADR-0003](../adr/0003-core-package-consumption.md)) |
| Removing the JVM gives no speedup | No performance guarantee from the architecture alone | Not assessed | Measure cold launch, warm analysis, memory and end-to-end builds separately ([DESIGN-0007](../design/0007-benchmark-protocol-and-comparison-rules.md)) |

<!--docz:risks:end-->

<!--docz:criteria:start-->
## Success Criteria

Approve the local engine milestone when [INV-0001](../investigation/0001-reproduce-the-compiler-toolchain.md) through [INV-0005](../investigation/0005-run-and-cancel-native-tools.md) establish a usable compiler, a reuse decision, correct invalidation, restart safety and process cleanup. A failed reuse experiment can proceed with an independent adapter after recording the reason. Defer full Starlark, remote execution, untrusted workloads and self-hosting until their own gates pass.

<!--docz:criteria:end-->

<!--docz:references:start-->
## References

- [IMPL-0002: Milestones and release gates](../impl/0002-milestones-and-release-gates.md)
- [DESIGN-0005: Bazel compatibility and differential testing](../design/0005-bazel-compatibility-and-differential-testing.md)
- [INV-0008: Blood compiler and core package assessment](../investigation/0008-blood-compiler-and-core-package-assessment.md)
- [IMPL-0001: Phase zero feasibility spikes](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
