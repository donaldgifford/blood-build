# blood-build

A native, polyglot build engine written in
[Blood](https://github.com/anomalyco/blood). The goal is a build that a
developer can run from a fresh checkout, change one input, and learn precisely
why each command ran or was skipped, with no JVM behind the engine.

This repository is at an early stage. The seven feasibility experiments have
run (M0). The first milestone of the engine, M1, is `bb build`: it builds a
generator, a C compile and a link from a manifest, keeps results in a
content-addressed store and reruns only what changed. It has been tested on
Linux x86-64 and macOS arm64, accepts only trusted workspaces, and has no
sandbox.
[tests/m1/README.md](tests/m1/README.md) says what was tested and what was
not. All twelve architecture decisions are still Proposed.

## Where to start

1. [RFC-0001](docs/rfc/0001-a-native-polyglot-build-system-in-blood.md) states
   the proposal and its first release contract.
2. [INV-0008](docs/investigation/0008-blood-compiler-and-core-package-assessment.md)
   reviews what the upstream Blood source offers for reuse.
3. [spikes/README.md](spikes/README.md) has the seven feasibility experiments
   and their evidence.
4. [tests/m1/README.md](tests/m1/README.md) has the local engine's hosts,
   exclusions and reproduction recipe. [pkg/README.md](pkg/README.md)
   describes its packages.
5. [IMPL-0002](docs/impl/0002-milestones-and-release-gates.md) lists the
   milestones that come next.

The [documentation index](docs/README.md) lists everything else: design
documents, decisions, the benchmark protocol and the milestones.

## Working here

```sh
mise install        # pinned tools: docz, just, linters
just                # list the recipes
just blood-install  # the pinned Blood compiler, checked against a committed hash
just check          # lint, check, unit tests, the recovery matrix and the M1 exit tests
just build          # build bb into ./build
```

The Blood recipes need Clang 16 or newer on `PATH`.

The documents are managed with [docz](https://github.com/donaldgifford/docz).
Create one with `docz create <type> "<title>"`, and run `docz update` after
editing so the indexes and tables of contents stay current.

## Layout

```text
cmd/bb/         the bb command
pkg/            the engine packages
internal/       host-specific calls and a test program
fixtures/       fixed inputs for tests and demonstrations
tests/          the recovery matrix and the M1 exit tests
spikes/         the feasibility experiments and their evidence
tools/          the verified compiler install
docs/           RFC, ADRs, design documents, plans and investigations
.docz.yaml      docz configuration
justfile        task runner
mise.toml       pinned tools
```

The layout follows
[DESIGN-0006](docs/design/0006-repository-layout-and-dependency-rules.md). A
directory it proposes is created when its first consumer arrives.

## Conventions

See `CLAUDE.md` for the operating notes and `CONTRIBUTING.md` for branches,
commits and pull requests.

## License

[Apache-2.0](LICENSE).
