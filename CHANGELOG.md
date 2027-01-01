# Changelog

All notable changes to this project are documented here. The format is
based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and
this project adheres to [Semantic Versioning](https://semver.org/).

## [unreleased]

### Features

- *(spikes)* Add the phase zero spike runners
- *(workspace)* Add the root engine workspace
- *(query)* Add the graph model and the incremental evaluator
- *(cas)* Add the blob store
- *(cache)* Add the result index
- *(query)* Let a stored result answer a run
- *(platform)* Add the host-specific checks
- *(executor)* Run one command in a staging directory
- *(executor)* Put each tool's digest in the command text
- *(query)* Hand out independent actions together
- *(scheduler)* Add the resource pool
- *(workspace)* Add path identity and the input view
- *(workspace)* Read the manifest
- *(bb)* Add bb build

### Bug Fixes

- *(cas)* Give each process its own temporary output name
- *(store)* Follow links when looking at tools, inputs and outputs
- *(bb)* Remove staging directories left by killed builds

### Other

- Add the Apache-2.0 license

### Documentation

- Import the blood-build design documents into docz
- Describe the project in README and add CLAUDE.md
- Record the phase zero spike results
- Point CLAUDE.md at the spike runners
- Publish the M0 hosts, exclusions and recipe
- *(impl)* Plan M1, the local engine
- *(impl)* Gate macOS on a hosted runner
- *(impl)* Pin the compiler through the workspace manifest
- *(design)* Write the DESIGN-0003 question as docz 2.11 reads it
- Describe the Blood gate and the toolchain pin
- *(pkg)* Describe the graph and query packages
- *(impl)* Record the cost of verifying a blob on every hit
- *(pkg)* Describe the store, the index and how they are tested
- *(m1)* Publish hosts, exclusions, the recipe and conditions
- Describe the engine as it now is
- *(impl)* Record the first CI run and complete IMPL-0003

### Performance

- *(bb)* Notice the end of a build within 2 ms

### Testing

- *(fixtures)* Add the hello fixture for the M1 demonstration
- *(query)* Carry the INV-0003 oracle over as the regression suite
- *(cache)* Sweep the publish path for power loss
- *(store)* Run the INV-0004 recovery matrix against the packages
- *(m1)* Add the M1 exit tests

### Miscellaneous Tasks

- Fit the template tooling to this repository
- *(spikes)* Move the pin to Blood 0.0.29
- *(claude)* Enable the blood plugin
- *(workspace)* Pin the compiler to Blood 0.0.29
- *(just)* Add the Blood gate to just check
- *(tools)* Install the pinned compiler against a pinned hash
- Run the Blood gate on Linux
- Run the Blood gate on the hosted macOS runner

