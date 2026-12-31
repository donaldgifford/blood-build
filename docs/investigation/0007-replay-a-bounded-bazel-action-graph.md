---
id: INV-0007
title: "Replay a bounded Bazel action graph"
status: Concluded
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# INV-0007: Replay a bounded Bazel action graph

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
  - [Observation 1: what the export holds](#observation-1-what-the-export-holds)
  - [Observation 2: the replay matches Bazel byte for byte](#observation-2-the-replay-matches-bazel-byte-for-byte)
  - [Observation 3: unsupported actions are named](#observation-3-unsupported-actions-are-named)
  - [Observation 4: manually supplied inputs](#observation-4-manually-supplied-inputs)
  - [Observation 5: a warm store hides a missing tool](#observation-5-a-warm-store-hides-a-missing-tool)
  - [Not covered](#not-covered)
- [Conclusion](#conclusion)
- [Recommendation](#recommendation)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:question:start-->
## Question

Can a bounded Bazel action graph, exported with aquery, be replayed in an independent execution root to byte-identical output?

<!--docz:question:end-->

<!--docz:hypothesis:start-->
## Hypothesis

_Not covered in the imported source document._

<!--docz:hypothesis:end-->

<!--docz:context:start-->
## Context

Spike 06 of the phase zero plan in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md). Record the result there.

**Triggered by:** RFC-0001, ADR-0009, ADR-0010, ADR-0012, DESIGN-0005

<!--docz:context:end-->

<!--docz:approach:start-->
## Approach

Use a disposable Bazel workspace with a pinned version. Create an empty MODULE.bazel and a BUILD.bazel containing this deterministic fixture.

```python
genrule(
    name = "hello",
    outs = ["hello.txt"],
    cmd = "echo hello > $@",
)
```

Capture the reference before implementing replay.

```bash
set -eu
evidence=$(mktemp -d)
bazel --version > "$evidence/version.txt"
bazel build //:hello
bazel aquery 'deps(//:hello)' --output=jsonproto > "$evidence/actions.json"
cp bazel-bin/hello.txt "$evidence/expected.txt"
printf 'hello\n' | cmp - "$evidence/expected.txt"
```

Inspect actual spawn arguments, shell, setup scripts, execution requirements and environment. Capture required external context separately. Only replay a trusted export. Construct an independent execution root containing the declared closure, with no previous outputs. Compare the result with cmp, then repeat after restart. Remove one required tool and require an explicit failure in a fresh cache.

Document every manually supplied input. Add a deliberately unsupported action and ensure the importer reports its identity and reason. Expand to a small C fixture only after the generator passes.

### Acceptance and evidence

Retain the export, supplemental input manifest, byte comparison, action counts and unsupported diagnostics. Declare level 1 only for the fixture actually reproduced. See the compatibility plan in [DESIGN-0005](../design/0005-bazel-compatibility-and-differential-testing.md).

<!--docz:approach:end-->

<!--docz:environment:start-->
## Environment

| Component | Version / Value |
| --------- | --------------- |
| Host | Linux 6.18.68 x86-64 (NixOS) |
| Bazel | 9.2.0, pinned by `.bazelversion` and started through bazelisk 1.29.0, in a disposable workspace with its own output root |
| Compiler | Seed v0.0.28, `blood 0.0.28 (#de7e0ab5, store vintage #b6a0044a)`, Clang 21.1.8 |
| Fixture | Four targets in [`spikes/inv-0007/fixture/`](../../spikes/inv-0007/fixture/): the `hello` genrule, a second genrule that reads its output, and two deliberately unsupported actions |
| Replayer | Its own importer, the store from [INV-0004](0004-recover-a-persistent-build-after-interruption.md) and the runner from [INV-0005](0005-run-and-cancel-native-tools.md), built as one package |

<!--docz:environment:end-->

<!--docz:findings:start-->
## Findings

### Result record

| Field | Value |
| ----- | ----- |
| Date | 2026-12-30 |
| Operator | Claude Code, in a session run by Donald Gifford |
| Local commit | `9e992bc`, plus the uncommitted runner and package |
| Runner | [`spikes/inv-0007/run.sh`](../../spikes/inv-0007/run.sh) |
| Fixture | [`spikes/inv-0007/fixture/`](../../spikes/inv-0007/fixture/) and the package in [`spikes/inv-0007/replay/`](../../spikes/inv-0007/replay/) |
| Raw logs | Outside the repository, under `$SPIKE_WORK/logs/inv-0007`. The export, the supplemental input manifest, the replay report and the step table are kept in [`spikes/inv-0007/results/`](../../spikes/inv-0007/results/) |
| Verdict | Pass, for level 1 on two genrule actions only |
| Affected ADRs | [ADR-0009](../adr/0009-build-definition-languages.md), [ADR-0010](../adr/0010-progressive-bazel-compatibility.md), [ADR-0012](../adr/0012-remote-execution-protocol.md) |

### How it was tested

Bazel built the fixture and exported its actions with `aquery --output=jsonproto` before any replay code ran. The replayer reads that export. For each supported action it makes a new execution root, copies in the declared inputs and nothing else, runs the exported arguments with the exported environment, and stores the declared outputs. Bazel's own outputs are never in its reach. Each replay is a fresh process.

### Observation 1: what the export holds

Four actions. The three genrules have this shape:

| Field | Value |
| ----- | ----- |
| Arguments | The absolute path of bash, `-c`, and a script that sources `external/bazel_tools/tools/genrule/genrule-setup.sh` and then runs the command |
| Environment | `PATH=/bin:/usr/bin:/usr/local/bin` |
| Inputs | The setup script, and for `shout` the output of `hello` |
| Execution requirements | None, except `no-cache` on the tagged target |

The file write action has no arguments at all. Its content is not in the export. The four spawn records are in [`results/spawns.jsonl`](../../spikes/inv-0007/results/spawns.jsonl).

### Observation 2: the replay matches Bazel byte for byte

| Step | Expected | Observed |
| ---- | -------- | -------- |
| Replay into an empty store | 2 executed, outputs identical | 2 executed. `hello.txt` and `shout.txt` compare equal with Bazel's |
| Repeat after restart, store kept | 0 executed | 0 executed, 2 hits, outputs identical |
| Repeat with an empty store | Same bytes | 2 executed, same digests, outputs identical |
| Replay with the shell at another path | Outputs identical | 2 executed, outputs identical |
| Remove the shell, fresh store | Explicit failure | Exit 3, `cannot start: .../tools/bash: No such file or directory`, no output |
| Control: overwrite a replayed output | The comparison reports it | Reported |

`shout` ran after `hello` and read its replayed output, so one artifact crossed between two execution roots.

### Observation 3: unsupported actions are named

| Target | Mnemonic | Reason reported |
| ------ | -------- | --------------- |
| `//:written` | FileWrite | `mnemonic FileWrite is not in the supported set (Genrule)` |
| `//:tagged` | Genrule | `execution requirement no-cache is not supported` |

Each line carries the label, the mnemonic and Bazel's action key. Neither produced an output. With the supplemental inputs withheld, all four actions were refused and the two genrules named the missing setup script. An export that is not JSON exits 2.

### Observation 4: manually supplied inputs

| Input | How it was supplied |
| ----- | ------------------- |
| `external/bazel_tools/tools/genrule/genrule-setup.sh` | Copied by hand from Bazel's execution root. It belongs to Bazel's embedded tools, not to the workspace |
| bash | Not copied. Every action names it by absolute path. NixOS has no `/bin/bash`, so Bazel itself needed `--shell_executable` to build the fixture |

Their digests are in [`results/inputs.tsv`](../../spikes/inv-0007/results/inputs.tsv). Bazel's output directories were created by the replayer, because the export does not list them.

### Observation 5: a warm store hides a missing tool

With the shell removed and the store kept, the replay exited 0 with two hits. The action key holds the shell's path as text, not its content. A tool named by absolute path is outside the declared inputs, in Bazel's export and in this replayer alike.

### Not covered

- **The C fixture.** The plan says to expand to C only after the generator passes. It passed, and the C fixture was not attempted.
- **`PATH`.** The exported `PATH` names directories that hold no tools on this host. The fixture commands use shell builtins only, so this was not exercised.
- **Tree artifacts, runfiles, middlemen, param files and symlink actions.**
- **Bazel's sandbox and its own action cache.** Nothing was compared with them.
- **Other Bazel versions.** Only 9.2.0.
- **Executable bits on inputs.** The setup script is sourced, not run.

<!--docz:findings:end-->

<!--docz:conclusion:start-->
## Conclusion

**Answer:** Yes, for the fixture reproduced. Two genrule actions exported by Bazel 9.2.0 were replayed in independent execution roots with byte-identical outputs, repeated after restart, and failed explicitly without their shell. Everything else was reported as unsupported with a reason. That is level 1 for these two actions and no more.

<!--docz:conclusion:end-->

<!--docz:recommendation:start-->
## Recommendation

- For [ADR-0010](../adr/0010-progressive-bazel-compatibility.md): the level 1 path works end to end on a genrule. Keep the rule that an action outside the supported set is named and refused, never guessed at.
- Treat `genrule-setup.sh` and the shell as part of every genrule's closure. An importer must capture Bazel's embedded tools, or the supported subset stays at what a person copies by hand.
- Put the content of tools named by absolute path into the action key, or refuse them. Observation 5 is a stale hit waiting for a tool upgrade.
- For [ADR-0009](../adr/0009-build-definition-languages.md) and [ADR-0012](../adr/0012-remote-execution-protocol.md): this experiment reads an action export. It says nothing about evaluating Starlark or about a remote execution protocol.
- Attempt the C fixture next, and record how much of the C toolchain closure the export leaves out.

<!--docz:recommendation:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [ADR-0009](../adr/0009-build-definition-languages.md)
- [ADR-0010](../adr/0010-progressive-bazel-compatibility.md)
- [ADR-0012](../adr/0012-remote-execution-protocol.md)
- [DESIGN-0005](../design/0005-bazel-compatibility-and-differential-testing.md)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
