---
id: INV-0005
title: "Run and cancel native tools"
status: Concluded
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# INV-0005: Run and cancel native tools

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
  - [Observation 1: compile and link through the runner](#observation-1-compile-and-link-through-the-runner)
  - [Observation 2: the fixtures](#observation-2-the-fixtures)
  - [Observation 3: the checks can fail](#observation-3-the-checks-can-fail)
  - [Observation 4: two behaviors to design around](#observation-4-two-behaviors-to-design-around)
  - [Platform calls and bindings](#platform-calls-and-bindings)
  - [Not covered](#not-covered)
- [Conclusion](#conclusion)
- [Recommendation](#recommendation)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:question:start-->
## Question

Can the proposed runner reproduce a C compile and link, preserve exit status, reject a missing output, and cancel a job without leaving child processes?

<!--docz:question:end-->

<!--docz:hypothesis:start-->
## Hypothesis

_Not covered in the imported source document._

<!--docz:hypothesis:end-->

<!--docz:context:start-->
## Context

Spike 04 of the phase zero plan in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md). Record the result there.

**Triggered by:** RFC-0001, ADR-0011, DESIGN-0004

<!--docz:context:end-->

<!--docz:approach:start-->
## Approach

Create the reference result in an empty temporary directory on a host with a C compiler.

```bash
set -eu
trial=$(mktemp -d)
cd "$trial"
printf '%s\n' '#include <stdio.h>' 'int main(void) { puts("hello"); return 0; }' > hello.c
cc -c hello.c -o hello.o
cc hello.o -o hello
test "$(./hello)" = hello
```

Reproduce those two commands through the proposed runner using the same compiler, system headers and linker inputs. Give compile and link different execution roots. Only declared artifacts cross between roots. Record the host toolchain as a local dependency until its full closure is captured.

Add fixtures that pass a filename containing spaces, emit large concurrent stdout and stderr, fail with exit 7, return zero without an output, and launch a sleeping child. Cancel the sleeping job and inspect the process group and staging directory. Check that an unlisted environment sentinel is absent.

### Acceptance and evidence

Require hello on stdout, preserved exit status, no stream deadlock, rejected missing output and no surviving fixture children. Record platform calls and any required bindings. Run only trusted fixtures.

<!--docz:approach:end-->

<!--docz:environment:start-->
## Environment

| Component | Version / Value |
| --------- | --------------- |
| Host | Linux 6.18.68 x86-64 (NixOS) |
| Compiler | Seed v0.0.28, `blood 0.0.28 (#de7e0ab5, store vintage #b6a0044a)` |
| C compiler | `cc` is Clang 21.1.8, the Nix wrapper. It is a local dependency: its closure was not captured |
| Fixtures | Trusted fixtures only, in [`spikes/inv-0005/fixtures/`](../../spikes/inv-0005/fixtures/) and inline in the runner script |

<!--docz:environment:end-->

<!--docz:findings:start-->
## Findings

### Result record

| Field | Value |
| ----- | ----- |
| Date | 2026-12-30 |
| Operator | Claude Code, in a session run by Donald Gifford |
| Local commit | `9e992bc`, plus the uncommitted runner and package |
| Runner | [`spikes/inv-0005/run.sh`](../../spikes/inv-0005/run.sh) |
| Fixture | The package in [`spikes/inv-0005/runner/`](../../spikes/inv-0005/runner/) and the scripts in [`spikes/inv-0005/fixtures/`](../../spikes/inv-0005/fixtures/) |
| Raw logs | Outside the repository, under `$SPIKE_WORK/logs/inv-0005`. The lifecycle table, the toolchain record and the step table are kept in [`spikes/inv-0005/results/`](../../spikes/inv-0005/results/) |
| Verdict | Pass. 17 rows, no mismatch |
| Affected ADRs | [ADR-0011](../adr/0011-native-interoperability.md) |

### How it was tested

The runner is a Blood program of about 190 lines. It starts one command in a staging directory, with an environment that holds only what the caller lists, in its own process group. It polls for exit every 20 ms and cancels when a named file appears. When the command exits zero it moves each declared output to a destination directory. It removes the staging directory in every case.

### Observation 1: compile and link through the runner

| Step | Observed |
| ---- | -------- |
| Reference build with `cc` directly | `hello` prints hello |
| Compile in root one, holding only `hello.c` | ok. Only `hello.o` was promoted |
| Link in root two, holding only `hello.o` | ok. The program prints hello |
| Compare with the reference | `hello.o` and `hello` are byte-identical to the reference |

The job's `PATH` held the directories of the tools the fixtures name and nothing else. It is in [`results/toolchain.txt`](../../spikes/inv-0005/results/toolchain.txt).

### Observation 2: the fixtures

| Fixture | Required | Observed |
| ------- | -------- | -------- |
| Filename containing spaces | One argument, contents on stdout | ok |
| 8 MiB on stdout and 8 MiB on stderr at once | No deadlock | ok. 8388608 bytes on each, not mixed |
| Fail with exit 7 | Status preserved | `exit 7`, and the output written before the failure was kept |
| Return zero without the declared output | Rejected | `missing-output out.txt`. Nothing promoted |
| Write an undeclared file | Not required | Only the declared file was promoted |
| Die from SIGTERM | Not required | `signal 15` |
| Program that does not exist | Not required | `spawn-error`, naming the program |
| Cancel a job with a sleeping child | No surviving children | `cancelled`. One sleeping child before, none in the group after. Staging removed, the partial output not promoted |
| Unlisted environment sentinel | Absent | The job saw `PATH` and the one listed variable only |

### Observation 3: the checks can fail

- The same sleeping fixture, with only its parent killed, left its child running. The survivor check sees a survivor when there is one.
- The sentinel was seen when it was listed.

### Observation 4: two behaviors to design around

- **A job that exits zero can leave a child behind.** A fixture that started a 3 second child and exited was reported ok after 0.1 seconds, and the child was still running. The runner did not wait on the open pipes, and it did not kill the group. Group cleanup happened only on cancel.
- **Captured output is text.** `std.sys.Output` holds stdout and stderr as `str`. Four bytes that were not UTF-8 came back as eight. `std.sys.run_bytes` and `BytesOutput` keep bytes. They were not used here.

### Platform calls and bindings

No FFI binding was written. The package asks for the capabilities `Stdio`, `Fs`, `Env`, `Process` and `Clock`. From `std.sys` it uses `command`, `arg`, `in_dir`, `Command.env`, `SpawnOptions.piped`, `spawn_io`, and on the child `pid`, `wait_within`, `close` and `abort`. The standard library source shows the child placed in its own group with `setpgid`, and `abort` signalling the negative group id.

### Not covered

- A sandbox. The staging directory limits what is promoted, not what the command can read or write. A command can read any host file.
- A captured toolchain closure. `cc` is whatever the host provides.
- Timeouts, resource limits, and output larger than memory. Both streams were held in memory.
- macOS and Windows.
- `blood lint` reports two findings, both catch arms that drop a file error. They were recorded and not fixed.

<!--docz:findings:end-->

<!--docz:conclusion:start-->
## Conclusion

**Answer:** Yes. The runner reproduced the compile and link with identical bytes, preserved exit status, did not deadlock on large concurrent streams, rejected a missing output, hid an unlisted environment variable, and left no child after a cancel.

<!--docz:conclusion:end-->

<!--docz:recommendation:start-->
## Recommendation

- For [ADR-0011](../adr/0011-native-interoperability.md): process control needs no binding of our own at this revision. `std.sys` covers spawn, exact environment, process groups, streaming capture and group kill.
- Kill the process group after every job, not only on cancel, so that a job that exits zero cannot leave a child behind.
- Capture output as bytes. Do not use `Output.stdout` for anything the engine stores or hashes.
- Treat the staging directory as a promotion boundary only. Hermeticity needs the sandbox work in [DESIGN-0004](../design/0004-scheduling-process-execution-and-isolation.md).
- Combine this runner with the store from [INV-0004](0004-recover-a-persistent-build-after-interruption.md) before [INV-0007](0007-replay-a-bounded-bazel-action-graph.md), as [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md) orders.

<!--docz:recommendation:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [ADR-0011](../adr/0011-native-interoperability.md)
- [DESIGN-0004](../design/0004-scheduling-process-execution-and-isolation.md)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
