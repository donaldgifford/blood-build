# Engine packages

Each directory is one Blood package and a member of the root workspace. The
plan is [IMPL-0003](../docs/impl/0003-m1-local-engine.md). The layout follows
[DESIGN-0006](../docs/design/0006-repository-layout-and-dependency-rules.md).

| Package | What it holds | Depends on |
| ------- | ------------- | ---------- |
| `graph` | Actions, where their inputs come from, and graph faults | Nothing |
| `query` | The read-replay memo and the build session that decides what is still valid | `graph` |

## How a build is evaluated

`query.Session` never touches a file or starts a process. Its caller asks
`next` in a loop and answers each step:

| Step | The caller |
| ---- | ---------- |
| `Observe(path)` | Reports the file's digest, or that it is absent, with `file` |
| `Run { name, reads }` | Runs the action and reports the output digest or the failure with `ran` |
| `Done` | Reads each target's result with `outcome` |

`query.Engine` holds the memos between builds. A memo records the action's
definition, every read it made in order, and the digest of its output. An
action is valid when its definition and its reads are unchanged. Only a
successful run makes a memo.

The tests in `query` are the INV-0003 oracle: every change is built
incrementally and compared with a clean evaluation written separately.
