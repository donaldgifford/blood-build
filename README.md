# blood-build

A design and feasibility plan for a native, polyglot build engine written in
[Blood](https://github.com/anomalyco/blood). The goal is a build that a
developer can run from a fresh checkout, change one input, and learn precisely
why each command ran or was skipped, with no JVM behind the engine.

This repository is at the proposal stage. It holds documents and experiment
recipes. There is no engine, no benchmark result and no completed feasibility
run yet. All twelve architecture decisions are still open.

## Where to start

1. [RFC-0001](docs/rfc/0001-a-native-polyglot-build-system-in-blood.md) states
   the proposal and its first release contract.
2. [INV-0008](docs/investigation/0008-blood-compiler-and-core-package-assessment.md)
   reviews what the upstream Blood source offers for reuse.
3. [IMPL-0001](docs/impl/0001-phase-zero-feasibility-spikes.md) orders the
   seven feasibility experiments that come next.

The [documentation index](docs/README.md) lists everything else: design
documents, decisions, the benchmark protocol and the milestones.

## Working on the documents

```sh
mise install   # pinned tools: docz, just, linters
just           # list the recipes
just check     # lint markdown, YAML and workflows, and validate the documents
```

The documents are managed with [docz](https://github.com/donaldgifford/docz).
Create one with `docz create <type> "<title>"`, and run `docz update` after
editing so the indexes and tables of contents stay current.

## Layout

```text
docs/           RFC, ADRs, design documents, plans and investigations
.docz.yaml      docz configuration
justfile        task runner
mise.toml       pinned tools
```

Source directories such as `cmd/`, `pkg/` and `spikes/` are proposed in
[DESIGN-0006](docs/design/0006-repository-layout-and-dependency-rules.md) and
are created when their first consumer arrives.

## Conventions

See `CLAUDE.md` for the operating notes and `CONTRIBUTING.md` for branches,
commits and pull requests.

## License

Apache-2.0. The `LICENSE` file has not been added yet.
