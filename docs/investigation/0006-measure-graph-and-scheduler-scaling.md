---
id: INV-0006
title: "Measure graph and scheduler scaling"
status: Concluded
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# INV-0006: Measure graph and scheduler scaling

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
  - [How it was tested](#how-it-was-tested)
  - [Deviations from the benchmark protocol](#deviations-from-the-benchmark-protocol)
  - [Observation 1: the acceptance rules hold](#observation-1-the-acceptance-rules-hold)
  - [Observation 2: the scheduler costs about 80 ns a node with one worker](#observation-2-the-scheduler-costs-about-80-ns-a-node-with-one-worker)
  - [Observation 3: workers help once an action costs microseconds](#observation-3-workers-help-once-an-action-costs-microseconds)
  - [Observation 4: real processes hide the queue](#observation-4-real-processes-hide-the-queue)
  - [Observation 5: memory is about 50 to 65 bytes a node](#observation-5-memory-is-about-50-to-65-bytes-a-node)
  - [Observation 6: an edit costs time in proportion to the whole graph](#observation-6-an-edit-costs-time-in-proportion-to-the-whole-graph)
  - [Not covered](#not-covered)
- [Conclusion](#conclusion)
- [Recommendation](#recommendation)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:question:start-->
## Question

Do the graph and scheduler give identical outputs across worker counts, with correct dependency ordering, bounded concurrency and clean cancellation, as graphs grow from 1,000 to one million nodes?

<!--docz:question:end-->

<!--docz:hypothesis:start-->
## Hypothesis

_Not covered in the imported source document._

<!--docz:hypothesis:end-->

<!--docz:context:start-->
## Context

Spike 05 of the phase zero plan in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md). Record the result there.

**Triggered by:** RFC-0001, ADR-0007, ADR-0008, DESIGN-0004

<!--docz:context:end-->

<!--docz:approach:start-->
## Approach

Generate chain, balanced tree, repeated diamond and wide fan-out graphs. Assign stable integer IDs and retain the seed, node count, edge count and generator revision. Start with 1,000 nodes and progress through 10,000, 100,000 and one million. Attempt ten million only within a predeclared memory budget.

1. Evaluate deterministic in-memory actions with one worker, then 2, 4 and the available CPU count.
2. Change one leaf and then a shared root. Compare executed IDs with a serial reference.
3. Repeat with simulated CPU and memory costs. Log peak reservations and prove they never exceed capacity.
4. Insert one failing branch, one oversized request and cancellation under load. Verify that waiters drain and permits return.
5. Repeat representative sizes with the real runner to separate queue overhead from process startup.

Record build, validation, invalidation and recovery times. Estimate incremental bytes per node using the difference between two sizes of the same graph family. Capture edge density alongside memory.

### Acceptance and evidence

Require identical outputs across worker counts, correct dependency ordering, bounded concurrency and clean cancellation. Report the largest measured graph and any budget-limited skips. Follow the benchmark protocol in [DESIGN-0007](../design/0007-benchmark-protocol-and-comparison-rules.md).

<!--docz:approach:end-->

<!--docz:environment:start-->
## Environment

| Component | Version / Value |
| --------- | --------------- |
| Host | Linux 6.18.68 x86-64 (NixOS), Intel Core i9-9900K, 8 cores and 16 threads, 31 GiB |
| Compiler | Seed v0.0.28, `blood 0.0.28 (#de7e0ab5, store vintage #b6a0044a)`, Clang 21.1.8, default `blood build` |
| Graph families | Chain, balanced tree, repeated diamond and wide fan-out |
| Graph sizes | 1,000 to ten million nodes. Ten million ran inside a budget of 8 GiB of address space |
| Workers | 1, 2, 4 and 16 |
| Conditions | CPU governor `powersave`, no CPU affinity, other processes running. Recorded in [`results/conditions.txt`](../../spikes/inv-0006/results/conditions.txt) |

<!--docz:environment:end-->

<!--docz:findings:start-->
## Findings

### Result record

| Field | Value |
| ----- | ----- |
| Date | 2026-12-30 |
| Operator | Claude Code, in a session run by Donald Gifford |
| Local commit | `9e992bc`, plus the uncommitted runner and package |
| Runner | [`spikes/inv-0006/run.sh`](../../spikes/inv-0006/run.sh), reduced by [`summarize.py`](../../spikes/inv-0006/summarize.py) |
| Fixture | The package in [`spikes/inv-0006/scale/`](../../spikes/inv-0006/scale/). The graphs have no random seed: the family and the node count fix them. The generator's SHA-256 is in `conditions.txt` |
| Raw logs | All 636 samples are in [`results/raw.tsv`](../../spikes/inv-0006/results/raw.tsv), with medians in [`summary.tsv`](../../spikes/inv-0006/results/summary.tsv) and the checks in [`checks.tsv`](../../spikes/inv-0006/results/checks.tsv) |
| Verdict | Pass on the acceptance rules. The timings are a first reading, not a benchmark: see the deviations below |
| Affected ADRs | [ADR-0007](../adr/0007-worker-scheduling.md), [ADR-0008](../adr/0008-daemon-lifecycle.md) |

### How it was tested

One process builds one graph with one worker count and prints one row. An action mixes its id, its input and its dependencies' values into a 64-bit value. The scheduler is a pool of workers over one ready list behind one mutex, with reservations for simulated CPU and memory. A separate serial loop with no scheduler is the reference.

### Deviations from the benchmark protocol

[DESIGN-0007](../design/0007-benchmark-protocol-and-comparison-rules.md) asks for three warmups and 30 trials, fixed CPU affinity and a recorded power policy. This run used three warmups and five trials for the main grid, three trials for real processes and one for the other cells. Affinity was not fixed and the governor was `powersave`. No other build tool was measured. Read the timings as orders of magnitude.

### Observation 1: the acceptance rules hold

| Check | Samples | Verdict |
| ----- | ------- | ------- |
| Output equals the serial reference | 608 | ok |
| One digest per graph across worker counts and trials | 36 graphs | ok |
| Dependencies finish before dependents | 636 | ok |
| In-flight never exceeds the worker count | 636 | ok |
| Leaf edit and root edit run the same ids as the serial reference | 568 each | ok |
| Reservations never exceed capacity, by the scheduler's count and by the workers' own | 636 | ok |
| Permits return and nothing is left in flight | 636 | ok |
| A failing node fails once and stops its dependents | 4 | ok |
| An oversized request is rejected, not waited on | 4 | ok |
| Cancellation stops within one node per worker | 4 | ok |

The largest graph measured has ten million nodes and 20 million edges. No cell was skipped for the budget.

### Observation 2: the scheduler costs about 80 ns a node with one worker

Median milliseconds to build one million nodes whose actions cost nothing:

| Family | Edges | Generate | Serial reference | 1 worker | 2 | 4 | 16 |
| ------ | ----- | -------- | ---------------- | -------- | - | - | -- |
| Chain | 999,999 | 8.0 | 4.6 | 77 | 79 | 85 | 99 |
| Tree | 999,999 | 8.7 | 4.7 | 81 | 317 | 418 | 628 |
| Diamond | 1,333,332 | 10.6 | 5.0 | 78 | 80 | 84 | 97 |
| Fan-out | 1,999,996 | 13.2 | 6.2 | 82 | 339 | 379 | 627 |

With one worker the pool costs 77 to 82 ns a node against 5 to 6 ns for the serial loop. On the wide graphs more workers are slower: 16 workers take eight times as long as one. Every worker takes the one mutex twice per node.

Time grows in proportion to size from 1,000 to ten million nodes. Ten million nodes build in 0.76 to 0.84 seconds with one worker.

### Observation 3: workers help once an action costs microseconds

Median milliseconds for 100,000 nodes with 2,000 mixing rounds each, about 2.2 microseconds of work:

| Family | 1 worker | 2 | 4 | 16 | Speedup at 16 |
| ------ | -------- | - | - | -- | ------------- |
| Chain | 231 | 236 | 239 | 243 | 0.95 |
| Tree | 231 | 123 | 64 | 59 | 3.9 |
| Diamond | 230 | 235 | 271 | 343 | 0.67 |
| Fan-out | 232 | 125 | 65 | 61 | 3.8 |

The wide graphs reach 3.6 at four workers and stop near 3.9. A chain has nothing to run in parallel. A diamond is two wide, and extra workers made it slower and noisy: one sample took 520 ms.

### Observation 4: real processes hide the queue

A thousand nodes that each run `true`:

| Family | 1 worker | 2 | 4 | 16 |
| ------ | -------- | - | - | -- |
| Chain, ms | 550 | 534 | 524 | 522 |
| Fan-out, ms | 555 | 274 | 138 | 98 |

A process start costs about 0.55 ms. The same thousand nodes with no process take 0.08 ms in total, so the queue is about one part in 7,000 of a process-bound build. Fan-out reached 5.7 times at 16 workers.

### Observation 5: memory is about 50 to 65 bytes a node

From runs that hold only what a build needs, one worker:

| Family | Edges per node | Bytes per node, 100,000 to one million | One million to ten million | Peak at ten million |
| ------ | -------------- | -------------------------------------- | -------------------------- | ------------------- |
| Chain | 1.00 | 52.0 | 48.7 | 470 MiB |
| Tree | 1.00 | 52.0 | 48.7 | 469 MiB |
| Diamond | 1.33 | 54.7 | 51.3 | 495 MiB |
| Fan-out | 2.00 | 64.0 | 64.4 | 616 MiB |

A node here is two integers of bookkeeping, an input, a value and its edges in both directions. It has no name, no command line and no digest. Real nodes will be larger.

### Observation 6: an edit costs time in proportion to the whole graph

At ten million nodes, one worker:

| Step | Time |
| ---- | ---- |
| Validation: compare every input with the one remembered | 7 ms |
| Mark everything that depends on the shared root | 29 to 49 ms |
| Rebuild after the root edit, every node | 0.75 to 0.86 s |
| Rebuild after a leaf edit, one or two nodes | 6.3 to 28 ms |

The leaf rebuild runs two nodes and still takes milliseconds, because the probe sets up counters for every node before each build. A real scheduler should size that work by the dirty set.

### Not covered

- Recovery from disk. Nothing here is persistent.
- Dynamic dependencies. Every graph is known before it runs.
- Random or mixed graphs, and graphs whose ids are not already in dependency order.
- A second scheduler design. Only one mutex over one ready list was measured.
- Fairness, priorities and starvation under reservations.

<!--docz:findings:end-->

<!--docz:conclusion:start-->
## Conclusion

**Answer:** Yes for correctness, with a limit on scaling. Outputs were identical across worker counts, order and capacity held, and failure, an oversized request and cancellation all drained cleanly, up to ten million nodes. The single-lock scheduler does not scale with workers when actions are cheap.

<!--docz:conclusion:end-->

<!--docz:recommendation:start-->
## Recommendation

- For [ADR-0007](../adr/0007-worker-scheduling.md): a worker pool with reservations is correct at this scale, and one global lock is enough when actions are processes. It is the wrong design for in-process actions that cost less than a microsecond. Decide which of the two the engine must serve before choosing a finer-grained queue.
- Size the setup of an incremental build by the dirty set, not by the graph.
- For [ADR-0008](../adr/0008-daemon-lifecycle.md): building a ten million node graph in memory took about 0.1 seconds and validating it 7 ms. That is the cost of an in-memory graph already in hand. Loading one from disk was not measured, and that is the number the decision needs.
- Repeat the timings under the full protocol in [DESIGN-0007](../design/0007-benchmark-protocol-and-comparison-rules.md) before quoting any of them outside this document.

<!--docz:recommendation:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [ADR-0007](../adr/0007-worker-scheduling.md)
- [ADR-0008](../adr/0008-daemon-lifecycle.md)
- [DESIGN-0004](../design/0004-scheduling-process-execution-and-isolation.md)
- [DESIGN-0007](../design/0007-benchmark-protocol-and-comparison-rules.md)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
