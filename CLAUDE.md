# blood-build

A native, polyglot build engine written in Blood. It holds documents, the phase zero experiments and their evidence, and the M1 local engine: `bb build` over a manifest, tested on one Linux host (IMPL-0003).

## Route

- **What we are building and why:** RFC-0001 in `docs/rfc/`.
- **Decisions:** `docs/adr/`. All twelve are Proposed.
- **How each part should work:** `docs/design/`. DESIGN-0006 holds the proposed source layout. DESIGN-0007 is the benchmark protocol.
- **What to do next, and in what order:** IMPL-0003 (M1, the local engine, in progress) in `docs/impl/`. IMPL-0002 holds the milestones M0 to M6. M0 is complete. IMPL-0001 (phase zero experiments) is complete.
- **Experiments and research:** `docs/investigation/`. INV-0001 to INV-0007 are the feasibility spikes. INV-0008 is the upstream source review.
- **What M1 does, its hosts, exclusions and how to reproduce it:** `tests/m1/README.md`. `pkg/README.md` describes the engine packages.
- **Spike runners and evidence:** `spikes/README.md` has the reproduction recipe, supported hosts and known exclusions. `spikes/inv-000N/run.sh`, one per feasibility spike, with small results in `spikes/inv-000N/results/`. Each works outside the repository and prints `RESULT INV-000N PASS`, `FAIL` or `BLOCKED`. Set `SPIKE_WORK` to a scratch directory to reuse the upstream checkout and seed between runs. They need Clang 16 or newer on PATH.
- **Everything, in reading order:** `docs/README.md`.
- **Write Blood (FFI shapes, owners, fake services):** the `blood-patterns` skill from the `blood-development` plugin.
- **Blood style, naming, visibility, version differences:** the `blood-reference` skill. It fetches upstream docs into `docs/blood/VERSION/`, which git ignores.
- **Document tooling:** the `docz` skills and the `docz` CLI.

## Workflow

```sh
just lint    # markdown, YAML, Actions and docz documents
just check        # the pre-commit gate: lint, blood-check, test, test-recovery and test-m1
just blood-check  # blood check and blood lint over the workspace
just test         # blood test over the workspace
just test-recovery  # the INV-0004 kill matrix against the store packages
just test-m1      # the M1 exit tests against the bb program
just build        # build bb into ./build, which git ignores
just blood-install  # install the pinned compiler, checked against a committed hash
```

- Create a document with `docz create <type> "<title>"`. Change a status with `docz status set`. Run `docz update` after any edit to a document.
- Do not run prettier across `docs/`. It breaks the tables of contents and index tables docz generates. docz documents are not wrapped. `just fmt-prettier FILE...` is for other markdown.
- CI runs `just lint`, and `just blood-check test test-m1` on Linux and on the hosted macOS runner with the pinned compiler. `just test-recovery` runs on Linux only. These jobs have not run yet: nothing from this branch has been pushed.
- The root `workspace.blood` pins the compiler and lists members under `cmd/`, `pkg/` and `internal/`. The spike packages are not members. The gate keeps its store in the user cache directory (`BLOOD_GATE_DB` overrides it).
- The Blood gate needs Clang 16 or newer on PATH.
- To move the pin, change `toolchain:` in `workspace.blood` and add the new archives' hashes to `tools/blood-toolchain/SHA256SUMS`.
- After commits, regenerate the changelog in its own `chore(changelog): ...` commit with `git-cliff -o CHANGELOG.md`. CI fails a pull request whose `CHANGELOG.md` is stale.

## Blood versions

Blood is pre-alpha and breaks between releases with no compatibility layer.

- The spike runners pin upstream revision `002958b7df8be248485b094495c78d8146795f32`, which names seed v0.0.29. The investigation records were written against `7be318d35b54b3aa3c11fc0e2386181ccc1b8014` and seed v0.0.28, and say so. The `blood` on PATH may be a different version. Check with `blood --version` before trusting a pattern or a doc.
- `just blood-docs [VERSION]` fetches that release's docs, skill and notes into `docs/blood/VERSION/`. The directory is ignored by git and shared between worktrees. The default is the `blood` on PATH. Run it again to refresh a version.
- Each release ships `UPGRADE.md` and `api-diff.txt`. `just blood-api-diff [VERSION]` prints both. Read them before upgrading and whenever something that worked stops compiling.
- `just blood-skill VERSION` vendors upstream's `blood` skill into `.claude/skills/blood`. It is committed, so review the diff. It has not been run yet.
- Look up a symbol with `blood map --sig` and `blood show --docs`, and a topic with `blood guide <topic>`. Do not rely on memory or copy signatures into documents.
- Pass `--db` with a scratch directory to every `blood` command, so no `.blood/` store lands beside sources.

## Invariants

- **Correctness before speed.** A warm build must match a clean build in paths, bytes and executable bits. Incorrect reuse blocks release regardless of speed.
- **Evidence before status.** An ADR stays Proposed until its investigation has run. Record the evidence, reviewer and decision date in the ADR before setting it to Accepted.
- **An investigation that has not run says so.** Do not fill in Findings or an Answer for a spike nobody ran. IMPL-0001 lists what each result record must contain.
- **Spike numbers moved.** The original plan numbered spikes 00 to 06. They are INV-0001 to INV-0007, so spike NN is INV number NN + 1.
- **Create source directories when their first consumer arrives.** The layout in DESIGN-0006 is a proposal.
- **Run experiment commands in a disposable checkout,** never in this repository's working tree.
- **`Fs.stat` and `Fs.exists` describe a link, not its target.** Use `cas.real_stat` or `cas.is_file` for a tool, an input or an output. This host keeps its tools behind links.
- **A task worker cannot use `std.sys.Env` or `std.sys.Signals`.** Read the environment before the workers start and pass values in. Watch signals on the thread that opened the watcher.
