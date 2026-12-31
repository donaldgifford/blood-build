# Phase zero spikes

The seven feasibility experiments of
[IMPL-0001](../docs/impl/0001-phase-zero-feasibility-spikes.md). This page is the
M0 publication that
[IMPL-0002](../docs/impl/0002-milestones-and-release-gates.md) asks for:
supported hosts, known exclusions, a reproduction recipe and benchmark
conditions.

Each spike has a runner, the Blood package or fixture it builds, and the small
evidence of its last recorded run in `results/`. The full result record is in
the investigation document.

| Spike | Runner | Record |
| ----- | ------ | ------ |
| Reproduce the compiler toolchain | `inv-0001/run.sh` | [INV-0001](../docs/investigation/0001-reproduce-the-compiler-toolchain.md) |
| Consume `blood_core` outside the compiler | `inv-0002/run.sh` | [INV-0002](../docs/investigation/0002-consume-bloodcore-outside-the-compiler.md) |
| Build the three-action oracle | `inv-0003/run.sh` | [INV-0003](../docs/investigation/0003-build-the-three-action-oracle.md) |
| Recover a persistent build after interruption | `inv-0004/run.sh` | [INV-0004](../docs/investigation/0004-recover-a-persistent-build-after-interruption.md) |
| Run and cancel native tools | `inv-0005/run.sh` | [INV-0005](../docs/investigation/0005-run-and-cancel-native-tools.md) |
| Measure graph and scheduler scaling | `inv-0006/run.sh` | [INV-0006](../docs/investigation/0006-measure-graph-and-scheduler-scaling.md) |
| Replay a bounded Bazel action graph | `inv-0007/run.sh` | [INV-0007](../docs/investigation/0007-replay-a-bounded-bazel-action-graph.md) |

## Supported hosts

One host has run the spikes. Nothing else is supported yet.

| Host | State |
| ---- | ----- |
| Linux x86-64, NixOS, kernel 6.18, btrfs | All seven pass, on 2026-12-30 |
| Other Linux distributions | Not tried |
| macOS on Apple silicon | Not tried. It is a supported host for M1. The runners download the Linux seed and use Linux interfaces, so they need porting first |
| Windows, other architectures | Not tried |

On NixOS the seed compiler is a generic binary and runs only because `nix-ld` is
enabled. INV-0007 needs a shell passed to Bazel by hand, because NixOS has no
`/bin/bash`.

## Known exclusions

- **Power loss.** INV-0004 tests process kills. Directories are not synced.
- **The upstream store.** INV-0004 uses a local store. `store_v2` was not tried.
- **A sandbox.** INV-0005 limits what a job's outputs are, not what it can read.
- **A leftover child.** INV-0005 kills a job's process group only on cancel.
- **Bytes on stdout.** INV-0005 captures output as text.
- **Full benchmark protocol.** See the conditions below.
- **C actions from Bazel.** INV-0007 replays two genrule actions and no more.
- **Tools named by absolute path.** They are outside the action key in INV-0007.
- **Lint.** `blood lint` findings in the INV-0004, INV-0005 and INV-0007
  packages are recorded, not fixed.

## Reproduce

A runner never writes into this repository. It works in `$SPIKE_WORK`, or in a
new temporary directory when that is unset. Set it to keep the upstream
checkout, the seed and the raw logs between runs. A full set of runs leaves
about 9 GiB there.

Tools needed on `PATH`:

| Tool | Needed by |
| ---- | --------- |
| `git`, `curl`, `jq`, `sha256sum`, `awk` | Every runner |
| Clang 16 or newer, as `clang` | Every runner. The seed compiler calls it |
| `cc`, `timeout`, `pgrep` | INV-0005 |
| `python3`, `nproc`, `timeout` | INV-0006 |
| `python3`, `bash`, `cmp`, and `bazel` or `bazelisk` | INV-0007. Set `BAZEL` to choose one |

Run them in order. INV-0001 downloads the seed that the pinned upstream revision
names and verifies its SHA-256. The others reuse it.

```sh
export SPIKE_WORK="$(mktemp -d)"
for n in 1 2 3 4 5 6 7; do
  "spikes/inv-000${n}/run.sh" | tail -n 1
done
```

Each prints one last line: `RESULT INV-000N PASS`, `FAIL` or `BLOCKED`, with a
reason after `FAIL` or `BLOCKED`. A missing tool gives `BLOCKED`. Raw logs are
under `$SPIKE_WORK/logs/inv-000N`.

The pins:

| Input | Value |
| ----- | ----- |
| Upstream Blood revision | `7be318d35b54b3aa3c11fc0e2386181ccc1b8014` |
| Seed | v0.0.28, linux-x86_64, SHA-256 `6722f48ec0407017595c0539682077132385607710f1657e3766884a6483365b` |
| Bazel, for INV-0007 | 9.2.0, from `inv-0007/fixture/.bazelversion` |

INV-0007 builds its replayer from three places: `inv-0007/replay/`,
`inv-0004/pstore/store.blood` and `inv-0005/runner/job.blood`. A change to
either of the last two changes INV-0007.

## Benchmark conditions

Only INV-0006 reports timings. They did not follow
[DESIGN-0007](../docs/design/0007-benchmark-protocol-and-comparison-rules.md)
in full, so read them as orders of magnitude.

| Condition | Protocol | The recorded run |
| --------- | -------- | ---------------- |
| Warmups | 3 | 3 |
| Trials | 30 | 5 for the main grid, 3 for real processes, 1 elsewhere |
| CPU affinity | Fixed | Not fixed |
| Power policy | Recorded and frozen | Governor `powersave`, recorded |
| Other load | None | Other processes were running |
| Tools compared | Bazel, Buck2, Ninja | None |
| Host | Recorded | Intel Core i9-9900K, 8 cores and 16 threads, 31 GiB |

The conditions of a run are written to `conditions.txt` beside its results. Set
`TRIALS` to change the trial count of the main grid.
