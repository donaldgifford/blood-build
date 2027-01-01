# Engine packages

Each directory is one Blood package and a member of the root workspace. The
plan is [IMPL-0003](../docs/impl/0003-m1-local-engine.md). The layout follows
[DESIGN-0006](../docs/design/0006-repository-layout-and-dependency-rules.md).

| Package | What it holds | Depends on |
| ------- | ------------- | ---------- |
| `graph` | Actions, where their inputs come from, and graph faults | Nothing |
| `query` | The read-replay memo and the build session that decides what is still valid | `graph` |
| `cas` | Blobs named by the BLAKE3 digest of their bytes, and the fault hooks at publication boundaries | Nothing |
| `cache` | The result index: one record per action key, holding what the action read and produced | `cas`, `graph`, `query` |
| `executor` | Runs one command in a staging directory and reports how it ended | `cas` |
| `scheduler` | The ready list with CPU and memory reservations | Nothing |
| `workspace` | Path identity, the manifest, and the view of input files | `cas`, `graph` |

`cmd/bb` joins them into the `bb` command. `internal/platform` holds what
differs between hosts. `internal/storetest` is a test program.

## How a build is evaluated

`query.Session` never touches a file or starts a process. Its caller asks
`next` in a loop and answers each step:

| Step | The caller |
| ---- | ---------- |
| `Observe(path)` | Reports the file's digest, or that it is absent, with `file` |
| `Run { name, reads }` | Runs the action and reports the output digest or the failure with `ran`. It may ask again first, to get other work that does not need this action |
| `Wait` | Reports an action that is running before it asks again |
| `Done` | Reads each target's result with `outcome` |

`query.Engine` holds the memos between builds. A memo records the action's
definition, every read it made in order, and the digest of its output. An
action is valid when its definition and its reads are unchanged. Only a
successful run makes a memo.

The tests in `query` are the INV-0003 oracle: every change is built
incrementally and compared with a clean evaluation written separately.

## How a result is stored

A blob is written to a temporary file, synced, renamed to its digest, and the
directory is synced. Then the record is written the same way, under a lock.
Nothing names a blob before its bytes are durable.

A record is the persisted memo of one successful run. Its key is the digest of
the action's definition and every read, absent files included, so it can
answer only for exactly those. A hit needs a whole record whose subject hashes
to its key and a blob that hashes to its name. Anything else is a miss and the
action runs again. The first output committed for a key is kept while its blob
is intact.

An output reaches the workspace by copy, with its executable bit set when the
file is created. A stored blob is never linked into a workspace.

## How the store is tested

| Test | What it covers |
| ---- | -------------- |
| `blood test` in `cas` and `cache` | Unit tests, and a power loss sweep: the standard library cuts before and after every mutating file system call of a publish and drops or tears what was not synced |
| `just test-recovery` | The INV-0004 matrix, 97 rows. `internal/storetest` builds a fixture through the real packages. `tests/recovery/run.sh` kills it at every publication boundary, corrupts and evicts stored data, races two publishers, and compares each restart with a clean build |

`BB_FAULT=point:action` makes a process kill itself at a named boundary.
`BB_PAUSE=point:action:FILE` makes it wait there. Both do nothing when unset.

## How a command is run

`executor.run` takes a command, its whole environment, a staging directory and
the outputs it must make. It reports one of four outcomes, and a caller treats
them differently:

| Outcome | Meaning | The staging directory |
| ------- | ------- | --------------------- |
| `Succeeded` | Exit 0 and every declared output exists | Kept for the caller to publish from, then removed with `discard` |
| `ToolFailed` | A non-zero exit, a signal, or a missing output | Removed |
| `Cancelled` | The cancel file appeared | Removed |
| `Infrastructure` | The engine could not start the command or handle its files | Removed |

The process group is killed after every job, so a command that exits 0 cannot
leave a child behind. Both streams go straight to files as bytes. A program
must be named by absolute path, and `spec_of` puts its content digest in the
action's definition.

## How `bb build` joins the parts

Workers share one lock over the session and the pool. Each worker, with the
lock held, answers the session's questions until there is a command to run:

1. A file question is answered from `workspace.View`.
2. An action is looked up in `cache.Index` by its definition and reads. A
   record with an intact blob answers it, and the output is put in the
   workspace if it is not already there.
3. Otherwise the action goes to `scheduler.Pool` and starts when its
   reservation fits.

Without the lock, the worker stages the inputs, runs the command, then
publishes in the order INV-0004 proved: the blob, the record, the workspace.

The exit tests of M1 and what they exclude are in
[tests/m1/README.md](../tests/m1/README.md).
