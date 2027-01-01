# M1: the local engine

This page is the M1 publication that
[IMPL-0002](../../docs/impl/0002-milestones-and-release-gates.md) asks for:
supported hosts, known exclusions, a reproduction recipe and benchmark
conditions. The plan it closes is
[IMPL-0003](../../docs/impl/0003-m1-local-engine.md).

M1 is `bb build`: it reads a manifest, runs a generator, a C compile and a
link, keeps every result in a content-addressed store, and on the next build
runs only what changed.

**bb accepts only trusted workspaces.** It has no sandbox. See the exclusions.

## Supported hosts

| Host | State | Source of the result |
| ---- | ----- | -------------------- |
| Linux x86-64, NixOS, kernel 6.18, btrfs | All exit tests pass, 2027-01-01 | A run by hand |
| Linux x86-64, Ubuntu (`ubuntu-latest`) | Unit tests, the recovery matrix and all exit tests pass, 2027-01-01 | CI |
| macOS arm64 (`macos-latest`) | Unit tests and all exit tests pass, 2027-01-01. The recovery matrix has not run there | CI |
| Windows, other architectures | Not tried | |

The CI results are from [the first CI
run](https://github.com/donaldgifford/blood-build/actions/runs/53191733693), 2027-01-01, at commit `15ce952`.
Nothing has been run by hand on a Mac. The recorded rows in `results/` and the
benchmark are from the NixOS host.

## What was tested

`tests/m1/run.sh` runs the five exit tests against the `bb` program, in copies
of `fixtures/hello` outside the repository. `results/m1.tsv` is its last
recorded run: 47 rows, no mismatch.

| Test | Rows | What a row checks |
| ---- | ---- | ----------------- |
| Build | 1 | The fixture builds. Outputs match `fixtures/hello/expected`. The program prints its text |
| Clean parity | 4 | A warm build equals a clean build in paths, bytes and executable bits: after an edit, after its undo, after a comment, after outputs are deleted or damaged |
| No-op | 1 | A repeat build runs nothing and rewrites no output |
| Relocation | 2 | A copied workspace, and a second workspace on a shared store, have the same keys and run nothing |
| Cancellation | 4 | SIGINT and SIGTERM: exit 130, no process left, no partial output, and the next build reuses what had finished |
| Recovery | 25 | SIGKILL at each of 8 publication boundaries of each of 3 actions, then a correct build. One control |
| Failure | 8 | Exit statuses 1 and 2, and what is left behind |
| Scheduling | 2 | Four independent actions run together with `--jobs 4` and one at a time with `--jobs 1` |

Two more suites run in the same gate:

- `blood test`: 66 unit tests, with a power loss sweep over the publish path.
- `tests/recovery/run.sh`: the INV-0004 recovery matrix against the store
  packages, 97 rows.

## Known exclusions

- **No sandbox.** An action runs in a directory that holds only its declared
  inputs. Nothing stops it reading any other file of the host by absolute
  path, and such a read is not in its key.
- **Host tools are local dependencies.** `bb` finds `cc` and `sh` on `PATH`
  and prints that the build is not hermetic. The digest in the key is of the
  file the name leads to. For a compiler wrapper that is the wrapper. The
  compiler behind it, the linker, system headers and libraries are not in the
  key.
- **Undeclared inputs.** There is no dependency discovery. A header that is
  not declared is not in the action's directory, so a local include fails, but
  a system header is read and not tracked.
- **One output file for each action.** No directory outputs.
- **The manifest is a stopgap.** `bb.json` exists so M1 can be demonstrated.
  The build definition language is not decided
  ([ADR-0009](../../docs/adr/0009-build-definition-languages.md)). It cannot
  declare the optional configuration file that the engine's graph supports.
- **No daemon and no memory between builds.** Every build hashes every input
  and every output it checks. There is no shortcut by modification time.
- **A blob is verified on every hit.** IMPL-0003 records the cost.
- **The first failure stops the build.** There is no keep-going mode.
- **The store only grows.** `bb` has no command to collect garbage. Temporary
  files of a killed build stay in the store. Its staging directory is removed
  by the next build.
- **A killed bb cannot kill its actions.** SIGINT and SIGTERM cancel cleanly.
  After SIGKILL, a command that was running keeps running.
- **SIGINT that was ignored at start stays ignored.** A shell without job
  control starts background commands that way.
- **Power loss.** The publish path is swept by a simulated disk that drops
  what was not synced. No real power loss was tried.
- **Memory reservations are declarations.** Nothing measures or limits what an
  action uses.
- **At most 64 workers.**
- **Two builds in one workspace at once.** The store packages are tested for
  it. `bb` is not.
- **An input that changes during a build** ends the build with status 3.

## Reproduce

Tools needed on `PATH`: `just`, `blood` (any version: it runs the compiler that
`workspace.blood` pins), Clang 16 or newer, `cc`, `sh`, `cmp`, `find`, `sort`,
`pgrep`, `sleep` and `bash`.

```sh
just blood-install   # once: the pinned compiler, checked against a committed hash
just test-m1         # builds bb and runs the exit tests outside the repository
```

The last line is `RESULT M1 PASS` or `RESULT M1 FAIL`. The rows are in
`m1.tsv` under the scratch directory, which is
`~/.cache/blood-build/scratch` unless `BLOOD_GATE_SCRATCH` is set.

To build the fixture by hand, in a copy:

```sh
just build                                   # writes build/bb
cp -R fixtures/hello "$(mktemp -d)/hello"    # note the path it prints
build/bb build -C /path/to/the/copy
/path/to/the/copy/bin/hello                  # hello from blood-build
build/bb build -C /path/to/the/copy          # 0 ran, 3 from the store
```

`build/bb help` lists the options and exit statuses.

## Benchmark conditions

`tests/m1/bench.sh` times `bb` on the hello fixture and writes samples in the
row format of
[DESIGN-0007](../../docs/design/0007-benchmark-protocol-and-comparison-rules.md).
It is **not** the comparison DESIGN-0007 describes. It runs one tool on one
small fixture, so these numbers say nothing about Bazel, Buck2 or Ninja, and
no performance claim is made from them.

What follows the protocol: three warmups and 30 trials for each scenario,
preconditions restored before every sample, startup included in wall time, the
output checked before a timing is kept, raw samples kept
(`results/bench.csv`), median with nearest-rank p95 and range reported, and
failed trials counted.

What does not: one tool, one fixture, four of the seven scenarios, no frozen
power policy or CPU affinity, no cgroup, and peak memory is the largest single
process and not the sum. `results/conditions.txt` has the host, versions and
settings.

Recorded on 2027-01-01, `--jobs 4`, no failed trial:

| Scenario | Median ms | p95 ms | Range ms | Actions run | From the store | Largest process MiB |
| -------- | --------- | ------ | -------- | ----------- | -------------- | ------------------- |
| Fresh: empty store | 116.8 | 166.1 | 108.7 to 176.8 | 3 | 0 | 96.1 |
| No-op | 30.3 | 30.6 | 13.8 to 30.7 | 0 | 3 | 2.9 |
| Equivalent output: a comment in `main.c` | 75.1 | 110.2 | 55.5 to 112.2 | 1 | 2 | 96.1 |
| Restore outputs: outputs removed, store kept | 12.9 | 13.5 | 12.3 to 13.7 | 0 | 3 | 2.9 |

One thing in these numbers is not explained. The no-op build does less work
than the restore build and takes more than twice as long at the median, in
three runs of the benchmark. Its fastest samples match the restore build. The
power policy was `powersave` and was not frozen, and the restore scenario
removes files before each sample while the no-op scenario does nothing, so CPU
frequency is the first suspect. It was not tested.

The 96 MiB is the C compiler, not `bb`.

To run it again (Linux, in bash, with GNU time and GNU date):

```sh
just build
GNU_TIME="$(type -P time)" tests/m1/bench.sh "$PWD/build/bb" "$PWD" "$(mktemp -d)/bench" 4
```

## Files

| Path | What it is |
| ---- | ---------- |
| `run.sh` | The exit tests |
| `bench.sh` | The benchmark |
| `cancel/` | A fixture with an action that never finishes, for the cancellation test |
| `results/m1.tsv` | The rows of the recorded exit test run |
| `results/bench.csv`, `results/summary.tsv` | The raw samples and their summary |
| `results/conditions.txt` | The host and settings of the recorded run |
