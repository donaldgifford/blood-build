---
id: INV-0003
title: "Build the three-action oracle"
status: Concluded
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# INV-0003: Build the three-action oracle

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Question](#question)
- [Hypothesis](#hypothesis)
- [Context](#context)
- [Approach](#approach)
  - [Acceptance and evidence](#acceptance-and-evidence)
- [Environment](#environment)
- [Findings](#findings)
  - [Result record](#result-record)
  - [Observation 1: every row matches, in both orders](#observation-1-every-row-matches-in-both-orders)
  - [Observation 2: the optional configuration behaves as required](#observation-2-the-optional-configuration-behaves-as-required)
  - [Observation 3: a deleted input is remembered as absent](#observation-3-a-deleted-input-is-remembered-as-absent)
  - [Observation 4: the matrix catches an evaluator that does not prune](#observation-4-the-matrix-catches-an-evaluator-that-does-not-prune)
  - [Observation 5: what the smallest passing evaluator needed](#observation-5-what-the-smallest-passing-evaluator-needed)
  - [Not covered](#not-covered)
- [Conclusion](#conclusion)
- [Recommendation](#recommendation)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:question:start-->
## Question

Does a tiny in-memory evaluator give correct output and pruning for the three-action fixture across the whole edit matrix, in both action orders?

<!--docz:question:end-->

<!--docz:hypothesis:start-->
## Hypothesis

_Not covered in the imported source document._

<!--docz:hypothesis:end-->

<!--docz:context:start-->
## Context

Spike 02 of the phase zero plan in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md). Record the result there.

**Triggered by:** RFC-0001, ADR-0004, DESIGN-0002

<!--docz:context:end-->

<!--docz:approach:start-->
## Approach

Implement a tiny in-memory evaluator with a counting executor. Use UTF-8 files a, b, c and d containing A, B, C and D respectively, each followed by a newline. Strip text from the first # onward and trim whitespace from each input. Action L concatenates a and b, R concatenates c and d, and F joins L and R with a slash. Initial output is `AB/CD`.

Start each row from a fresh copy of the warmed baseline except the first. Compare the result with an independent clean evaluation. Count executed actions separately from visited nodes.

| Change | Expected execution | Result |
|---|---|---|
| Cold build | L, R, F | AB/CD |
| Repeat or touch a | None | AB/CD |
| Replace a with X | L, F | XB/CD |
| Replace c with Y | R, F | AB/YD |
| Replace a with A#comment | L only | AB/CD |
| Delete b | Fail before serving F | Missing input |
| Add an edge from F back into L creating a cycle | Reject graph | Cycle path |

Reverse the order of independent actions and repeat. Then add optional configuration switching L from b to d. After switching, changing b must no longer affect L. Creating or deleting the optional configuration must trigger revalidation.

### Acceptance and evidence

Retain node visits, observed inputs, execution counts and final bytes per row. Pass only with correct output and pruning in both orders. Transfer the same fixture to the disk-backed test in [INV-0004](0004-recover-a-persistent-build-after-interruption.md).

<!--docz:approach:end-->

<!--docz:environment:start-->
## Environment

| Component | Version / Value |
| --------- | --------------- |
| Host | Linux 6.18.68 x86-64 (NixOS) |
| Compiler | Seed v0.0.28, `blood 0.0.28 (#de7e0ab5, store vintage #b6a0044a)`, Clang 21.1.8 |
| Evaluator | In-memory, written in Blood, with a counting executor. It depends on `std` only |
| Fixture | Files a, b, c and d; actions L, R and F |

<!--docz:environment:end-->

<!--docz:findings:start-->
## Findings

### Result record

| Field | Value |
| ----- | ----- |
| Date | 2026-12-30 |
| Operator | Claude Code, in a session run by Donald Gifford |
| Local commit | `9e992bc`, plus the uncommitted runner and package |
| Runner | [`spikes/inv-0003/run.sh`](../../spikes/inv-0003/run.sh) |
| Fixture | The package in [`spikes/inv-0003/oracle/`](../../spikes/inv-0003/oracle/). The fixture files are built in memory by `oracle.fixture` |
| Raw logs | Outside the repository, under `$SPIKE_WORK/logs/inv-0003`. The step table and the per-edit trace are kept in [`spikes/inv-0003/results/`](../../spikes/inv-0003/results/) |
| Verdict | Pass |
| Affected ADRs | [ADR-0004](../adr/0004-incremental-evaluator.md) |

### Observation 1: every row matches, in both orders

`executed` lists action bodies that ran, in the order they ran. `visited` lists nodes the evaluator looked at. Every result equals the independent clean evaluation.

| Change | Expected execution | Executed | Visited | Result |
| ------ | ------------------ | -------- | ------- | ------ |
| Cold build | L, R, F | L, R, F | L, R, F | AB/CD |
| Repeat or touch a | None | None | L, R, F | AB/CD |
| Replace a with X | L, F | L, F | L, R, F | XB/CD |
| Replace c with Y | R, F | R, F | L, R, F | AB/YD |
| Replace a with A#comment | L only | L | L, R, F | AB/CD |
| Delete b | Fail before serving F | None | L, R, F | missing input b |
| Add an edge from F back into L | Reject graph | None | L, F | cycle F > L > F |

With the independent actions reversed, the cold build executes R, L, F and visits in that order. Every other row has the same executed set and the same result. The fourteen rows are in [`results/trace.tsv`](../../spikes/inv-0003/results/trace.tsv).

A touch changes no content and the evaluator reads content only, so the repeat row and the touch row are one row.

### Observation 2: the optional configuration behaves as required

| Step | Executed | Result |
| ---- | -------- | ------ |
| Build with no configuration file | L, R, F | AB/CD, and L's recorded reads start with the absent file |
| Create the configuration naming d | L, F | AD/CD |
| Change b after the switch | None | AD/CD |
| Change d after the switch | L, R, F | AQ/CQ |
| Delete the configuration | L, F | AB/CD |

After the switch L's recorded reads no longer contain b. The old edge was replaced, not kept.

### Observation 3: a deleted input is remembered as absent

After b is deleted the build fails with no body run. Restoring b runs L and F and returns AB/CD. The failed result recorded b as absent, so its return was noticed.

### Observation 4: the matrix catches an evaluator that does not prune

With early cutoff switched off, the comment edit runs L and F and the row reports a mismatch. A planted false assertion also failed the run with `failed=1`.

### Observation 5: what the smallest passing evaluator needed

Five things, in about 210 lines of Blood for the model and the evaluator:

- a memo per action holding the definition it ran, its reads in order, and its outcome
- reads that record absence and a failed producer as observations
- validation that replays the reads and stops at the first that differs
- comparison of a producer's output, not of whether it ran
- the action definition in the memo, so an added edge invalidates the node. Without it the cycle row returned a stale hit

Two walks can enter one cycle at different nodes. The evaluator and the clean evaluation first reported `L > F > L` and `F > L > F`. Both are right. The report now starts a cycle at its smallest name.

### Not covered

- Persistence. The memo lives in memory and is lost with the process.
- Digests. A read holds the full text it saw and compares it. This fixture is a few bytes per file.
- Concurrency and shared in-flight evaluations. One thread walks the graph.
- Reuse of `blood_core`. The evaluator is independent, as [ADR-0004](../adr/0004-incremental-evaluator.md) asks for the reference.
- A failed build overwrites the node's previous memo. The design keeps earlier results under their old keys.

<!--docz:findings:end-->

<!--docz:conclusion:start-->
## Conclusion

**Answer:** Yes. The evaluator gives the correct output and the expected executions for every row of the edit matrix, in both action orders, and each result equals a clean evaluation.

<!--docz:conclusion:end-->

<!--docz:recommendation:start-->
## Recommendation

- Use this fixture and trace as the regression oracle that [DESIGN-0002](../design/0002-incremental-computation-and-dependency-tracking.md) names, and carry the same rows into the disk-backed test in [INV-0004](0004-recover-a-persistent-build-after-interruption.md).
- Keep the action definition inside whatever identifies a memo. The cycle row shows a stale hit without it.
- For [ADR-0004](../adr/0004-incremental-evaluator.md): this independent evaluator is the counting reference. The observation rules it needed match the ones `blood_core` enforces in [INV-0002](0002-consume-bloodcore-outside-the-compiler.md): absence is an observation and a changed read invalidates. The ADR stays Proposed until a reviewer and decision date are recorded.
- Replace full-text reads with digests before any fixture larger than this one.

<!--docz:recommendation:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [ADR-0004](../adr/0004-incremental-evaluator.md)
- [DESIGN-0002](../design/0002-incremental-computation-and-dependency-tracking.md)
- [INV-0004](0004-recover-a-persistent-build-after-interruption.md)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
