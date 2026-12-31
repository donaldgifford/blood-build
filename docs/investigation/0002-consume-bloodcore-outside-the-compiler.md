---
id: INV-0002
title: "Consume blood_core outside the compiler"
status: Concluded
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# INV-0002: Consume blood_core outside the compiler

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
  - [Observation 1: the package loads alone](#observation-1-the-package-loads-alone)
  - [Observation 2: the import closure is std and bind](#observation-2-the-import-closure-is-std-and-bind)
  - [Observation 3: the public helpers work for an independent consumer](#observation-3-the-public-helpers-work-for-an-independent-consumer)
  - [Observation 4: an arbitrary command does not fit without borrowing compiler vocabulary](#observation-4-an-arbitrary-command-does-not-fit-without-borrowing-compiler-vocabulary)
  - [Not covered](#not-covered)
- [Conclusion](#conclusion)
- [Recommendation](#recommendation)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:question:start-->
## Question

Does blood_core load outside the compiler workspace, do its public helpers work for an independent consumer, and does a generic stage fit without misusing a compiler phase?

<!--docz:question:end-->

<!--docz:hypothesis:start-->
## Hypothesis

_Not covered in the imported source document._

<!--docz:hypothesis:end-->

<!--docz:context:start-->
## Context

Spike 01 of the phase zero plan in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md). Record the result there.

**Triggered by:** RFC-0001, ADR-0003, ADR-0004, INV-0008

<!--docz:context:end-->

<!--docz:approach:start-->
## Approach

Begin in the upstream checkout from [INV-0001](0001-reproduce-the-compiler-toolchain.md). Create a fresh workspace with no compiler member. This is an experiment in package isolation. A missing dependency is useful evidence.

```bash
set -eu
trial=$(mktemp -d)
mkdir -p "$trial/pkg"
cp -R pkg/core "$trial/pkg/core"
cp LICENSE "$trial/LICENSE"
cd "$trial"
printf '%s\n' 'Workspace { members: ["pkg/core"] }' > workspace.blood
blood load --stage-only .
blood check pkg/core/
blood test pkg/core/
```

Use a fresh store and the seed's bundled standard library. Record missing dependencies, then add only the required pinned packages. Add a second consumer package that imports the public types. Generate an input digest, serialize and decode a record, and implement a stage observing two named inputs.

Run permutations of the same observations, repeated identical reads, conflicting reads and absent versus empty input. Require equal keys for equivalent observations, explicit rejection of contradictions and distinct identity for absence. Attempt to model an arbitrary external command without misusing a compiler phase.

### Acceptance and evidence

Report separately whether the package loads, whether public helpers work, and whether a generic stage fits. Capture the minimal dependency closure. If compiler-only types leak, isolate helpers or use an independent model. Update [ADR-0003](../adr/0003-core-package-consumption.md) and [ADR-0004](../adr/0004-incremental-evaluator.md).

<!--docz:approach:end-->

<!--docz:environment:start-->
## Environment

| Component | Version / Value |
| --------- | --------------- |
| Host | Linux 6.18.68 x86-64 (NixOS) |
| Upstream Blood revision | [`7be318d`](https://github.com/anomalyco/blood/tree/7be318d35b54b3aa3c11fc0e2386181ccc1b8014) |
| Compiler | Seed v0.0.28, `blood 0.0.28 (#de7e0ab5, store vintage #b6a0044a)`, Clang 21.1.8 |
| Checkout | The upstream checkout from [INV-0001](0001-reproduce-the-compiler-toolchain.md) |
| Store and standard library | A fresh `BLOOD_CACHE_DIR` and the seed's bundled standard library |

<!--docz:environment:end-->

<!--docz:findings:start-->
## Findings

### Result record

| Field | Value |
| ----- | ----- |
| Date | 2026-12-30 |
| Operator | Claude Code, in a session run by Donald Gifford |
| Local commit | `9e992bc`, plus the uncommitted runner and consumer |
| Runner | [`spikes/inv-0002/run.sh`](../../spikes/inv-0002/run.sh) |
| Fixture | `pkg/core` at the pin, and the consumer package in [`spikes/inv-0002/consumer/`](../../spikes/inv-0002/consumer/) |
| Raw logs | Outside the repository, under `$SPIKE_WORK/logs/inv-0002`. The step table and import closure are kept in [`spikes/inv-0002/results/`](../../spikes/inv-0002/results/) |
| Verdict | Pass. The experiment ran to the end and each of its three questions has an answer |
| Affected ADRs | [ADR-0003](../adr/0003-core-package-consumption.md), [ADR-0004](../adr/0004-incremental-evaluator.md) |

### Observation 1: the package loads alone

A workspace whose only member is `pkg/core` loads, checks and passes all 27 of its own tests with the seed's bundled standard library. No dependency was missing, so none was added.

| Step | Command | Observed |
| ---- | ------- | -------- |
| alone-load | `blood load --stage-only .` | `ok: load` |
| alone-check | `blood check pkg/core/` | `ok: check` |
| alone-test | `blood test pkg/core/` | 27 picked, 27 passed |

### Observation 2: the import closure is `std` and `bind`

The manifest declares no dependencies and `caps: []`. The non-test source names 28 distinct items outside the package, all in `std` or `bind`: `bind.Pack` and its reader, BLAKE3 key derivation in `std.hash`, `std.bytes`, `std.text`, and the `Eq`, `Ord` and `Hash` traits. It names nothing from the compiler. The list is in [`results/closure.txt`](../../spikes/inv-0002/results/closure.txt).

### Observation 3: the public helpers work for an independent consumer

The consumer package `bbprobe` depends on `blood_core` by name and uses only its public API. Its ten tests pass, and `blood check` and `blood lint` report nothing.

| Requirement | Result |
| ----------- | ------ |
| Generate an input digest | `input_digest` is stable and differs by content |
| Serialize and decode a record | A `CacheKey` round-trips through `packed` and `unpacked` |
| A stage observing two named inputs | A generic `Stage<R: Reads>` reads `left.txt` and `right.txt` through `asset_key` and a recorder captures both reads in order |
| Permutations of the same observations | Equal keys and equal judgments |
| Repeated identical reads | Folded into one |
| Conflicting reads | Rejected with `ReadFault.Inconsistent`, both for two digests and for present against absent |
| Absent against empty input | Different keys and different judgments |

A planted false assertion failed the run with `failed=1`, so a pass means the tests ran.

### Observation 4: an arbitrary command does not fit without borrowing compiler vocabulary

The traits `Reads` and `Stage` are generic and a consumer can implement both. The identity types are closed:

- `Product` needs a `Phase`. The enum has fourteen members, all compiler stages such as `Expand`, `Check`, `Emit` and `Link`. None means "run a tool". The consumer had to pick `.Unit`.
- `Output` and `OutputKey` need a `Facet`. The enum has 25 members, all compiler answers such as `TypedCore`, `Object` and `Executable`. The consumer had to pick `.Generated` for the bytes a command wrote.

The smallest incompatible types are therefore `Phase` and `Facet`. The rest of an action's identity did fit: the argument vector went into `Product.specialization`, the tool digest into `CacheSpace.toolchain`, and the action label into `Subject.Root`.

Two further constraints are worth knowing:

- `cache_key` fails on an empty read set. A command with no data files still needs at least one tracked read, such as its tool.
- `CACHE_FORMAT` is 49 at the pin and its history shows a bump for most compiler changes. Values that embed `Phase`, `Facet` or `CacheSpace.format` change meaning with the compiler.

### Not covered

- The traits `SnapshotSource`, `BloodStore`, `Catalog` and `Query` were not implemented by the consumer.
- The package was copied, not fetched as a dependency with `blood pkg add`.
- Only the pinned revision was tried.

<!--docz:findings:end-->

<!--docz:conclusion:start-->
## Conclusion

**Answer:** Yes for loading and for the public helpers, no for a generic stage without borrowed vocabulary.

- The package loads outside the compiler workspace. Its closure is `std` and `bind`.
- The public helpers work for an independent consumer: digests, packing, canonical cache keys, judgments and workspace paths.
- A generic stage can be written, but its identity must name a compiler `Phase` and a compiler `Facet`. That is the misuse the experiment was told to look for.

<!--docz:conclusion:end-->

<!--docz:recommendation:start-->
## Recommendation

- Take the partial reuse [ADR-0003](../adr/0003-core-package-consumption.md) allows. Keep our own action model for what a product and an output are, and reuse `blood_core` behind an adapter for the parts that are independently portable: `ContentDigest` and `digest`, `packed` and `unpacked`, `input_digest`, `Presence` and `Read`, `cache_key` and `judgment`, and `WorkspacePath`.
- Do not put `Phase`, `Facet`, `Product` or `OutputKey` in a public value. This follows the stop condition in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md): record the smallest incompatible type and continue with a local representation.
- For [ADR-0004](../adr/0004-incremental-evaluator.md), borrow the observation semantics as they stand: absence is an observation, equal reads fold, contradictory reads fail, and a key needs at least one read. [INV-0003](0003-build-the-three-action-oracle.md) should test them against an independent counting executor.
- An upstream request to open `Phase` and `Facet` needs a second real consumer first, as [INV-0008](0008-blood-compiler-and-core-package-assessment.md) says.

<!--docz:recommendation:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [ADR-0003](../adr/0003-core-package-consumption.md)
- [ADR-0004](../adr/0004-incremental-evaluator.md)
- [INV-0008](0008-blood-compiler-and-core-package-assessment.md)
- [INV-0001](0001-reproduce-the-compiler-toolchain.md)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
