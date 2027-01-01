---
id: IMPL-0003
title: "M1 local engine"
status: Completed
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD024 MD025 MD041 -->

# IMPL-0003: M1 local engine

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Objective](#objective)
- [Scope](#scope)
  - [In Scope](#in-scope)
  - [Out of Scope](#out-of-scope)
- [Implementation Phases](#implementation-phases)
  - [Phase 1: Workspace and gate](#phase-1-workspace-and-gate)
    - [Tasks](#tasks)
    - [Success Criteria](#success-criteria)
  - [Phase 2: Evaluator](#phase-2-evaluator)
    - [Tasks](#tasks-1)
    - [Success Criteria](#success-criteria-1)
  - [Phase 3: Store](#phase-3-store)
    - [Tasks](#tasks-2)
    - [Success Criteria](#success-criteria-2)
  - [Phase 4: Executor](#phase-4-executor)
    - [Tasks](#tasks-3)
    - [Success Criteria](#success-criteria-3)
  - [Phase 5: Scheduler, manifest and command](#phase-5-scheduler-manifest-and-command)
    - [Tasks](#tasks-4)
    - [Success Criteria](#success-criteria-4)
  - [Phase 6: Exit tests and publication](#phase-6-exit-tests-and-publication)
    - [Tasks](#tasks-5)
    - [Success Criteria](#success-criteria-5)
- [File Changes](#file-changes)
- [Testing Plan](#testing-plan)
- [Dependencies](#dependencies)
  - [Decisions needed first](#decisions-needed-first)
  - [The second host](#the-second-host)
  - [Other dependencies](#other-dependencies)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:objective:start-->
## Objective

Build the first engine code: a command that builds a generator, a C object and an executable from a manifest, on one machine, with a persistent cache. This is milestone M1 in [IMPL-0002](0002-milestones-and-release-gates.md).

**Implements:** [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)

<!--docz:objective:end-->

<!--docz:scope:start-->
## Scope

<!--docz:in-scope:start-->
### In Scope

- The evaluator, store and executor proven in [INV-0003](../investigation/0003-build-the-three-action-oracle.md), [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md) and [INV-0005](../investigation/0005-run-and-cancel-native-tools.md), moved from spike packages into engine packages.
- The gaps those spikes recorded.
- A scheduler, a manifest reader and a `bb build` command.
- The M1 exit tests: clean parity, no-op, relocation, cancellation and recovery.

<!--docz:in-scope:end-->

<!--docz:out-of-scope:start-->
### Out of Scope

- Requesting targets by label, locked tools and invalidation reasons. Those are M2.
- Bazel replay and BUILD files. Those are M3. The replayer from [INV-0007](../investigation/0007-replay-a-bounded-bazel-action-graph.md) stays a spike.
- A sandbox. The staging directory limits what is promoted, not what a command can read.
- A resident daemon, remote caching and remote execution.
- Building Blood sources. M1 builds a generator and C.

<!--docz:out-of-scope:end-->
<!--docz:scope:end-->

## Implementation Phases

Phases 2, 3 and 4 do not depend on each other and can run in any order after phase 1. Phase 5 needs all three.

---

<!--docz:phase:start-->
### Phase 1: Workspace and gate

The first engine code needs a workspace to live in and a gate that runs it. CI lints only today.

<!--docz:tasks:start-->
#### Tasks

- [x] Add a root `workspace.blood` that lists real packages only, so that the packages under `spikes/` are not discovered
- [x] Pin the compiler there with `toolchain: "0.0.29"`, so that the gate does not depend on the `blood` on PATH
- [x] Add `just test` and `just blood-check`, each passing a scratch `--db`, and make `just check` run them
- [x] Install the pinned compiler in CI with `blood toolchain install`, and run the gate there. The automatic download refuses to run in CI unless `BLOOD_TOOLCHAIN_AUTO=1` is set Done with `tools/blood-toolchain/install.sh` in place of `blood toolchain install`, because a fresh runner has no `blood` to run it. The installed compiler is the pinned one, so no automatic download happens. The job has not run yet: it needs a push
- [x] Find out whether `blood toolchain install` verifies a checksum. If it does not, keep the verified download that `spikes/lib.sh` does against `seed.json` It does: it checks the archive against the `SHA256SUMS.txt` of the same release and fails closed. That file is not pinned by this repository, and CI has no `blood` to run the command with, so `tools/blood-toolchain/install.sh` keeps the verified download against hashes committed in `tools/blood-toolchain/SHA256SUMS`
- [x] Add a `fixtures/` directory with the generator, C source and expected output manifest the demonstration builds
- [x] Confirm that the pin resolves on both hosts: Linux x86-64 and macOS arm64 Both resolve. [the first CI run](https://github.com/donaldgifford/blood-build/actions/runs/53191733693), 2027-01-01, at commit `15ce952`, installed blood 0.0.29 on `ubuntu-latest` and on `macos-latest`, each checked against its committed hash
- [x] Add a CI job on the hosted `macos-latest` runner that runs the same gate The job is in the workflow and passed on its first run

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- `just check` runs `blood check`, `blood lint` and `blood test` on every workspace member, on Linux x86-64 and on macOS arm64, locally and in CI
- No `.blood/` store appears beside sources

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 2: Evaluator

Turn the evaluator from [INV-0003](../investigation/0003-build-the-three-action-oracle.md) into `pkg/graph` and `pkg/query`. It stays independent of `blood_core`, as [ADR-0004](../adr/0004-incremental-evaluator.md) proposes.

<!--docz:tasks:start-->
#### Tasks

- [x] Move the model, the clean evaluation and the read-replay memo into packages with no process, file or parser imports `pkg/graph` holds the model. `pkg/query` holds the memo and a session that asks its caller to observe files and run actions. The clean evaluation lives in the query tests
- [x] Replace full-text reads with content digests
- [x] Keep the action definition in what identifies a memo
- [x] Keep a failed result from overwriting the last good memo Only a successful run makes a memo. A missing input or a failed run is recomputed on the next build
- [x] Carry the edit matrix and the optional-configuration rows over as the regression oracle

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- Every row of the INV-0003 trace passes in both action orders and equals the clean evaluation
- The evaluator with early cutoff switched off fails the oracle

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 3: Store

Turn the store from [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md) into `pkg/cas` and `pkg/cache`, and put the evaluator's memo on disk.

<!--docz:tasks:start-->
#### Tasks

- [x] Keep the publication order: temporary file, sync, rename to digest, manifest under a lock, materialize by copy
- [x] Persist the read-replay memo, including absent reads and the optional configuration A record holds the action's definition and every read, absent ones included, and is keyed by their digest. A hit needs a whole record whose subject hashes to its key
- [x] Record output modes and executable bits in the manifest
- [x] Name the I/O errors each catch arm expects. `blood lint` reported 13 findings in the spike No catch-all arm remains. `blood lint` reports nothing for `cas` and `cache`
- [x] Decide on directory syncs and add a fault that models power loss Both directories are synced after a rename. The power loss fault is `std.sim.sim_fs_cut_sweep` over the publish path: it cuts before and after every mutating file system call and drops or tears what was not synced. A publisher that commits the record first fails the same sweep
- [x] Measure the cost of verifying a blob on every hit and choose when to verify Measured on the NixOS host with a warm page cache, 20 repeats, three runs: 4.8 to 5.4 ms to verify a 16 MiB blob (about 0.3 ms per MiB) and 3.3 µs for a 2-byte blob, against 0.8 µs to check that it exists. Choice for M1: verify on every hit. It costs less than starting one process for anything under about 2 MiB, and it is what turns a corrupt or truncated blob into a rebuild. Revisit when the no-op benchmark of a large tree shows it

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- The INV-0004 recovery matrix passes against the packages, with the INV-0003 optional-configuration rows added
- No stale hit in any row
- `blood lint` reports nothing

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 4: Executor

Turn the runner from [INV-0005](../investigation/0005-run-and-cancel-native-tools.md) into `pkg/executor` with its OS calls in `internal/platform`.

<!--docz:tasks:start-->
#### Tasks

- [x] Kill the process group after every job, not only on cancel A job that exits zero with a child asleep ends at once with an empty group
- [x] Capture stdout and stderr as bytes, and stream them to files when they are large Both streams always go straight to files, whatever their size, so nothing is decoded and a process that outlives the command cannot hold the job on a pipe
- [x] Put the content digest of each tool named by absolute path into the action key, or refuse the action `spec_of` hashes every argument that names a file by absolute path and refuses a program that is not named by absolute path
- [x] Return outcome, exit code or signal, stream references, the staged output manifest and timing
- [x] Tell tool failure, infrastructure failure and user cancellation apart
- [x] Keep every OS-specific call in `internal/platform`, with peak memory and process-group checks that work on Linux and on macOS `platform` holds tool lookup, the process-group membership check (`pgrep -g`, which means the same on both hosts) and peak memory (`std.perf.peak_rss_bytes`). Run on Linux only so far

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- The INV-0005 lifecycle table passes against the packages
- A job that exits zero and leaves a child behind ends with no process in its group
- Bytes that are not UTF-8 come back unchanged
- Replacing a tool at the same path changes the action key

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 5: Scheduler, manifest and command

Join the three parts behind `cmd/bb` and a manifest. [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md) found one lock over one ready list correct and cheap enough when actions are processes.

<!--docz:tasks:start-->
#### Tasks

- [x] Add `pkg/scheduler` with CPU and memory reservations, and size the setup of an incremental build by the dirty set `Pool` is one ready list with reservations, kept behind one lock by its caller. It holds an entry only for an action that has to run, so setup follows the dirty set. The query session hands out independent actions together so that more than one can hold a reservation
- [x] Add `pkg/workspace` for path identity and the immutable input view A file's identity is its normalized path from the workspace root, so no key holds the workspace's location. The view hands an action a copy of an input only if the copy still has the digest and executable bit the build observed
- [x] Read a manifest that declares a generator, a C compile and a link `bb.json` at the workspace root. An input that is another action's output names that action. `fixtures/hello/bb.json` is the fixture's manifest
- [x] Add `bb build` with a stable exit status and one line per action that ran Exit 0 built, 1 an action failed or an input is missing, 2 unusable command line or manifest, 3 engine failure, 130 cancelled. SIGINT and SIGTERM cancel the build
- [x] Record the host C toolchain as a local dependency and say so in the output Each host tool's path and digest is printed with the words "local dependency: this build is not hermetic", written to `host-tools.tsv` in the store, and put in every action key that uses it. The digest is of the file the name leads to, which for a compiler wrapper is not the compiler

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- `bb build` makes the generator output, the C object and the executable from the fixture manifest
- The executable runs and prints the expected text

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:phase:start-->
### Phase 6: Exit tests and publication

The exit condition [IMPL-0002](0002-milestones-and-release-gates.md) sets for M1.

<!--docz:tasks:start-->
#### Tasks

- [x] Clean parity: a warm build equals a clean build in paths, bytes and executable bits `just test-m1`, on Linux x86-64: a warm build after an edit equals a clean build of the edit, and after the edit is undone equals the first clean build. A deleted, damaged or re-moded output is put back
- [x] No-op: a repeat build runs nothing `just test-m1`, on Linux x86-64: nothing runs and no output file is rewritten
- [x] Relocation: a moved workspace keeps its keys and runs nothing `just test-m1`, on Linux x86-64: a copied workspace with its store, and a second workspace sharing a store outside both, have the same keys and run nothing
- [x] Cancellation: a cancelled build leaves no process, no partial output and a store the next build can use `just test-m1`, on Linux x86-64: SIGINT and SIGTERM while an action's child sleeps. Exit 130, no process, no partial output, no staging directory, and the next build reuses what finished
- [x] Recovery: a kill at each publication boundary is followed by a correct build `just test-m1`, on Linux x86-64: SIGKILL at each of 8 boundaries for each of the 3 actions, 24 kills, each followed by a build whose outputs equal the clean build
- [x] Publish supported hosts, known exclusions, a clean reproduction recipe and benchmark conditions that follow [DESIGN-0007](../design/0007-benchmark-protocol-and-comparison-rules.md) : [tests/m1/README.md](../../tests/m1/README.md). The benchmark data is `bb` alone on the hello fixture in the DESIGN-0007 sample format. It is not the comparison DESIGN-0007 describes, and the page says so

<!--docz:tasks:end-->

<!--docz:criteria:start-->
#### Success Criteria

- All five tests pass on Linux x86-64 and on macOS arm64 *(Linux x86-64: pass, by hand on NixOS and in CI on `ubuntu-latest`. macOS arm64: pass, in CI on `macos-latest`. [the first CI run](https://github.com/donaldgifford/blood-build/actions/runs/53191733693), 2027-01-01, at commit `15ce952`: 47 rows and no mismatch on each)*
- The publication says which host results came from CI and which from a run by hand
- The M1 tasks in [IMPL-0002](0002-milestones-and-release-gates.md) are ticked

<!--docz:criteria:end-->
<!--docz:phase:end-->

---

<!--docz:file-changes:start-->
## File Changes

The paths follow [DESIGN-0006](../design/0006-repository-layout-and-dependency-rules.md). Create each one when its first consumer arrives.

| File | Action | Description |
| ---- | ------ | ----------- |
| `workspace.blood` | Add | The root workspace, listing engine packages only, with the `toolchain:` pin |
| `cmd/bb/` | Add | Argument parsing, exit status and output |
| `pkg/graph/`, `pkg/query/` | Add | Node identity, the read-replay memo and change pruning |
| `pkg/cas/`, `pkg/cache/` | Add | Blob storage and the result index |
| `pkg/scheduler/`, `pkg/executor/` | Add | Reservations, the execution contract and outcomes |
| `pkg/workspace/` | Add | Path identity and the input view |
| `internal/platform/` | Add | Process and file system calls |
| `internal/upstream/` | Not added | No phase used a `blood_core` helper. Hashing is `std.hash.blake3` |
| `internal/storetest/` | Add | A test program that builds the INV-0003 fixture through the store packages |
| `tests/recovery/`, `tests/m1/` | Add | The recovery matrix, the M1 exit tests, the benchmark and the M1 publication |
| `fixtures/` | Add | The generator and C fixture with its expected output manifest |
| `justfile`, `.github/workflows/ci.yml` | Modify | A Blood gate, locally and in CI |
| `spikes/` | Keep | The spike packages stay as they are, as the record of what was run |

<!--docz:file-changes:end-->

<!--docz:testing:start-->
## Testing Plan

Each spike's table becomes a test of the package that replaces it, so the evidence from phase zero keeps being checked:

| Source | Becomes |
| ------ | ------- |
| The edit matrix and trace from [INV-0003](../investigation/0003-build-the-three-action-oracle.md) | Unit tests of `pkg/query` |
| The recovery matrix from [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md) | A fault-injection test of `pkg/cas` and `pkg/cache`, run in fresh processes |
| The lifecycle table from [INV-0005](../investigation/0005-run-and-cancel-native-tools.md) | A fixture test of `pkg/executor` |
| The acceptance checks from [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md) | Tests of `pkg/scheduler` on small graphs |

Every test of reuse compares with a clean build. A warm result that differs from a clean result stops the phase until the case is a regression fixture, as [IMPL-0001](0001-phase-zero-feasibility-spikes.md) required of the spikes. Every table keeps a negative control.

<!--docz:testing:end-->

<!--docz:dependencies:start-->
## Dependencies

### Decisions needed first

These are open. This plan does not make them.

| Decision | Needed by | State |
| -------- | --------- | ----- |
| [ADR-0004](../adr/0004-incremental-evaluator.md): our own evaluator | Phase 2 | Proposed, with evidence from [INV-0003](../investigation/0003-build-the-three-action-oracle.md) |
| [ADR-0005](../adr/0005-persistence-boundary.md): a local store or the upstream store | Phase 3 | Proposed. [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md) met the contract with a local store and did not try the upstream one |
| [ADR-0006](../adr/0006-digest-and-identity-policy.md): digests and identity | Phases 2 to 4 | Proposed, with evidence from [INV-0004](../investigation/0004-recover-a-persistent-build-after-interruption.md) |
| [ADR-0011](../adr/0011-native-interoperability.md): process control through `std.sys` | Phase 4 | Proposed, with evidence from [INV-0005](../investigation/0005-run-and-cancel-native-tools.md) |
| [ADR-0007](../adr/0007-worker-scheduling.md): worker scheduling | Phase 5 | Proposed. [INV-0006](../investigation/0006-measure-graph-and-scheduler-scaling.md) supports one lock for process actions only |
| [ADR-0003](../adr/0003-core-package-consumption.md): which `blood_core` helpers to reuse behind an adapter | Any phase that hashes or packs | Proposed, with evidence from [INV-0002](../investigation/0002-consume-bloodcore-outside-the-compiler.md) |
| The manifest format for M1 | Phase 5 | Phase 5 reads a JSON file, `bb.json`, as a stopgap so that M1 can be demonstrated. It is not a decision about the build definition language: [ADR-0009](../adr/0009-build-definition-languages.md) is still Proposed and no experiment bears on it |
| Supported hosts for M1 | Phase 6 | Linux on x86-64 and macOS on Apple silicon. Decided by Donald Gifford on 2026-12-30. Tested on NixOS by hand, and on `ubuntu-latest` and `macos-latest` in CI |
| How macOS is gated | Phase 1 | A GitHub-hosted `macos-latest` runner. Decided by Donald Gifford on 2026-12-30. The job passed on its first run, 2027-01-01 |

### The second host

macOS on Apple silicon is a supported host for M1. The pinned seed ships a `macos-arm64` build. When this plan was written nothing had run there, and three things stood in the way:

- `spikes/lib.sh` downloads the `linux-x86_64` seed only. The engine gate uses the `toolchain:` pin instead, which upstream documents for macOS arm64.
- The spike runners and packages use Linux interfaces: `/proc/self/status` for peak memory, `pgrep -g`, `sha256sum`, `nproc` and `timeout`.
- CI runs on `ubuntu-latest` only.

The engine's own tests avoid the second point: peak memory is `std.perf.peak_rss_bytes`, the process-group check is `pgrep -g`, which both hosts have, and the exit tests use no `sha256sum`, `nproc` or `timeout`. CI has a job on `macos-latest`, which passed on its first run: the unit tests and the M1 exit tests. The recovery matrix runs on Linux only and has not run on macOS.

There is no ARM build node of our own. The macOS gate will run on GitHub's hosted `macos-latest` runner, which is Apple silicon. Every macOS result comes from that runner. Nothing has been run by hand on a Mac.

### Other dependencies

- Blood v0.0.29. The engine pins it once, with `toolchain:` in the root `workspace.blood`. The spike packages sit outside that workspace and keep using the seed their runners download. A new upstream release may break any of this: read its `UPGRADE.md` and `api-diff.txt` first.
- v0.0.29 was released on 2026-12-31. The spike runners were moved to it and all seven passed again with no source change. The reruns are listed in [spikes/README.md](../../spikes/README.md).
- Clang 16 or newer, and a host C compiler for the fixture.
- [IMPL-0002](0002-milestones-and-release-gates.md) M0, which is complete.

<!--docz:dependencies:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [IMPL-0002](0002-milestones-and-release-gates.md)
- [IMPL-0001](0001-phase-zero-feasibility-spikes.md)
- [DESIGN-0006](../design/0006-repository-layout-and-dependency-rules.md)
- [DESIGN-0007](../design/0007-benchmark-protocol-and-comparison-rules.md)
- [Spike runners and reproduction recipe](../../spikes/README.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
