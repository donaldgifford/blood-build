---
id: INV-0004
title: "Recover a persistent build after interruption"
status: Concluded
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# INV-0004: Recover a persistent build after interruption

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
  - [Observation 1: the required behaviors hold](#observation-1-the-required-behaviors-hold)
  - [Observation 2: kills at six points on four actions](#observation-2-kills-at-six-points-on-four-actions)
  - [Observation 3: input edits against the warmed store](#observation-3-input-edits-against-the-warmed-store)
  - [Observation 4: the large artifact is streamed](#observation-4-the-large-artifact-is-streamed)
  - [Observation 5: the checks can fail](#observation-5-the-checks-can-fail)
  - [What this does not show](#what-this-does-not-show)
- [Conclusion](#conclusion)
- [Recommendation](#recommendation)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:question:start-->
## Question

Does a persistent build recover correctly, with no stale hit, after interruption at each publication boundary?

<!--docz:question:end-->

<!--docz:hypothesis:start-->
## Hypothesis

_Not covered in the imported source document._

<!--docz:hypothesis:end-->

<!--docz:context:start-->
## Context

Spike 03 of the phase zero plan in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md). Record the result there.

**Triggered by:** RFC-0001, ADR-0005, ADR-0006, DESIGN-0003

<!--docz:context:end-->

<!--docz:approach:start-->
## Approach

Use the [INV-0003](0003-build-the-three-action-oracle.md) fixture with separate workspace, metadata and artifact directories. Add explicit fault injection at publication boundaries. Start each recovery check in a fresh process and compare with a clean build.

| Intervention | Required behavior |
|---|---|
| Restart with all data intact | Zero actions execute |
| Delete the materialized final output | Restore it from CAS without running F |
| Change a materialized copy | Cached blob remains unchanged |
| Kill before blob install | No manifest references the partial file |
| Kill after install but before index commit | Ignore or reclaim orphaned bytes |
| Corrupt a blob | Reject the hit and recover correct bytes |
| Run two publishers for one key | One consistent manifest or a reported conflict |
| Force eviction with an active reader | Reader completes or retries safely |
| Relocate input root | Identical portable actions retain keys |

Exercise a multi-megabyte artifact to detect whole-file buffering. Repeat faults with the metadata index removed. Distinguish process termination from a power-loss durability guarantee.

### Acceptance and evidence

Save the injection point, committed references, post-restart execution counts and recovered digests. Any stale hit blocks persistence. Record whether store_v2, a local index or an adapter met the contract.

<!--docz:approach:end-->

<!--docz:environment:start-->
## Environment

| Component | Version / Value |
| --------- | --------------- |
| Host | Linux 6.18.68 x86-64 (NixOS), btrfs |
| Compiler | Seed v0.0.28, `blood 0.0.28 (#de7e0ab5, store vintage #b6a0044a)`, Clang 21.1.8 |
| Fixture | The three-action fixture from [INV-0003](0003-build-the-three-action-oracle.md), plus action G, which copies a 16 MiB file |
| Directories | Separate workspace, metadata and artifact directories |
| Store | A local one written for this spike: one file per blob named by its BLAKE3 digest, and one manifest file per action key |

<!--docz:environment:end-->

<!--docz:findings:start-->
## Findings

### Result record

| Field | Value |
| ----- | ----- |
| Date | 2026-12-30 |
| Operator | Claude Code, in a session run by Donald Gifford |
| Local commit | `9e992bc`, plus the uncommitted runner and package |
| Runner | [`spikes/inv-0004/run.sh`](../../spikes/inv-0004/run.sh) |
| Fixture | The package in [`spikes/inv-0004/pstore/`](../../spikes/inv-0004/pstore/). Input digests are in [`results/fixture.sha256`](../../spikes/inv-0004/results/fixture.sha256) |
| Raw logs | Outside the repository, under `$SPIKE_WORK/logs/inv-0004`. The recovery matrix, the clean build report and the step table are kept in [`spikes/inv-0004/results/`](../../spikes/inv-0004/results/) |
| Verdict | Pass. 74 rows, no mismatch, no stale hit |
| Affected ADRs | [ADR-0005](../adr/0005-persistence-boundary.md), [ADR-0006](../adr/0006-digest-and-identity-policy.md) |

### How it was tested

An output is published in four steps: write a temporary file and sync it, rename it to its digest, write the manifest under a lock, copy the blob into the workspace. A fault is a `SIGKILL` the process sends itself at a named point, so nothing runs after it.

Every check runs in a fresh process. A row passes when the build executes exactly the expected actions, every manifest names a blob that hashes to its name, and every output equals a clean build in digest and in bytes on disk. All 74 rows are in [`results/recovery.tsv`](../../spikes/inv-0004/results/recovery.tsv).

### Observation 1: the required behaviors hold

| Intervention | Required behavior | Observed |
| ------------ | ----------------- | -------- |
| Restart with all data intact | Zero actions execute | None executed |
| Delete the materialized final output | Restore it from CAS without running F | F restored, none executed |
| Change a materialized copy | Cached blob remains unchanged | Blob bytes unchanged. The copy was restored, none executed. Tried on F and on G |
| Kill before blob install | No manifest references the partial file | No manifest named it. The restart executed the killed action and those after it |
| Kill after install but before index commit | Ignore or reclaim orphaned bytes | The restart ignored the orphan and executed the action. `collect` reclaimed one blob |
| Corrupt a blob | Reject the hit and recover correct bytes | Rejected and executed again, for a flipped byte and for a truncated file, on L, F and G |
| Run two publishers for one key | One consistent manifest or a reported conflict | Equal outputs: one manifest, no conflict. Different outputs: the first commit is kept and the second publisher reports a conflict and adopts it |
| Force eviction with an active reader | Reader completes or retries safely | The reader that had the blob open read all of it and verified it. A later reader got a clean miss. The next build executed all four actions |
| Relocate input root | Identical portable actions retain keys | Keys identical, none executed |

### Observation 2: kills at six points on four actions

Each of L, R, F and G was killed at each of six points, starting from an empty store: 24 rows. The same 24 were repeated with the metadata directory removed before the restart.

| Point | After restart |
| ----- | ------------- |
| Half of the blob written | The action and those after it execute |
| Before the rename to the digest | Same |
| After the rename, before the manifest | Same. The blob is an orphan |
| Half of the manifest written | Same |
| Before the manifest rename | Same |
| After the manifest rename | The action is a hit and is restored to the workspace. Those after it execute |
| Any point, metadata removed | All four execute |

Every one of the 48 restarts matched the clean build.

### Observation 3: input edits against the warmed store

| Change | Executed | Result |
| ------ | -------- | ------ |
| Replace a with X | L, F | XB/CD |
| Replace c with Y | R, F | AB/YD |
| Replace a with A#comment | L | AB/CD |
| Replace one byte of the 16 MiB file | G | AB/CD |

Each was compared with its own clean build. The comment edit runs L and reuses F, because F's key names the digest of L's output.

### Observation 4: the large artifact is streamed

Building all four actions, with the 16 MiB artifact hashed, copied, verified and materialized, peaked at 2484 kB of resident memory. Files are read in 64 KiB chunks.

### Observation 5: the checks can fail

Wrong bytes written over a materialized output with no rebuild were reported by the comparison. Ten unsynchronized pairs of publishers from an empty store all agreed with the clean build.

### What this does not show

- **Power loss.** A file is synced before its rename. The directory is not synced, so a rename may not survive a power cut. Only process termination was tested.
- **One file system.** btrfs on one machine.
- **store_v2.** The upstream store was not tried. The contract was met by a local store of about 450 lines.
- **The INV-0003 evaluator.** Keys here are computed from input digests before the action runs. The read-replay memo from [INV-0003](0003-build-the-three-action-oracle.md), with its negative reads and optional configuration, was not put on disk.
- **Eviction policy.** Eviction was forced by hand. There is no size limit, and no reader lease: a reader survives eviction because Linux keeps an open file readable after it is unlinked.
- **Lint.** `blood lint` reports 13 findings, mostly catch arms that turn any read error into a cache miss. They were recorded and not fixed.

<!--docz:findings:end-->

<!--docz:conclusion:start-->
## Conclusion

**Answer:** Yes, for process termination. After a kill at each publication boundary the build recovered with no stale hit, and every other intervention in the table behaved as required. Durability across power loss was not tested.

<!--docz:conclusion:end-->

<!--docz:recommendation:start-->
## Recommendation

- For [ADR-0005](../adr/0005-persistence-boundary.md): a local index met the contract. Keep the publication order used here: temporary file, sync, rename to digest, manifest under a lock, then materialize by copy. Verify a blob against its name before serving it.
- For [ADR-0006](../adr/0006-digest-and-identity-policy.md): keys built from workspace-relative paths and content digests survived a moved input root. Keep absolute paths out of keys.
- Before M3, decide on directory syncs and test them with a fault that models power loss.
- Put the [INV-0003](0003-build-the-three-action-oracle.md) read-replay memo on disk and run its optional-configuration rows through this matrix.
- Measure the cost of verifying every blob on every hit before choosing when to verify.

<!--docz:recommendation:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [ADR-0005](../adr/0005-persistence-boundary.md)
- [ADR-0006](../adr/0006-digest-and-identity-policy.md)
- [DESIGN-0003](../design/0003-graph-state-action-cache-and-artifact-storage.md)
- [INV-0003](0003-build-the-three-action-oracle.md)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
