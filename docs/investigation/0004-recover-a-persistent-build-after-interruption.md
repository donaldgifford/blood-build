---
id: INV-0004
title: "Recover a persistent build after interruption"
status: Open
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# INV-0004: Recover a persistent build after interruption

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
- [Conclusion](#conclusion)
- [Recommendation](#recommendation)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:question:start-->
## Question

Does a persistent build recover correctly, with no stale hit, after interruption at each publication boundary?

<!--docz:question:end-->

<!--docz:hypothesis:start-->
## Hypothesis

_Not covered in the imported source document._

<!--docz:hypothesis:end-->

<!--docz:context:start-->
## Context

Spike 03 of the phase zero plan in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md). Record the result there.

**Triggered by:** RFC-0001, ADR-0005, ADR-0006, DESIGN-0003

<!--docz:context:end-->

<!--docz:approach:start-->
## Approach

Use the [INV-0003](0003-build-the-three-action-oracle.md) fixture with separate workspace, metadata and artifact directories. Add explicit fault injection at publication boundaries. Start each recovery check in a fresh process and compare with a clean build.

| Intervention | Required behavior |
|---|---|
| Restart with all data intact | Zero actions execute |
| Delete the materialized final output | Restore it from CAS without running F |
| Change a materialized copy | Cached blob remains unchanged |
| Kill before blob install | No manifest references the partial file |
| Kill after install but before index commit | Ignore or reclaim orphaned bytes |
| Corrupt a blob | Reject the hit and recover correct bytes |
| Run two publishers for one key | One consistent manifest or a reported conflict |
| Force eviction with an active reader | Reader completes or retries safely |
| Relocate input root | Identical portable actions retain keys |

Exercise a multi-megabyte artifact to detect whole-file buffering. Repeat faults with the metadata index removed. Distinguish process termination from a power-loss durability guarantee.

### Acceptance and evidence

Save the injection point, committed references, post-restart execution counts and recovered digests. Any stale hit blocks persistence. Record whether store_v2, a local index or an adapter met the contract.

<!--docz:approach:end-->

<!--docz:environment:start-->
## Environment

| Component | Version / Value |
| --------- | --------------- |
| Fixture | The three-action fixture from [INV-0003](0003-build-the-three-action-oracle.md) |
| Directories | Separate workspace, metadata and artifact directories |

<!--docz:environment:end-->

<!--docz:findings:start-->
## Findings

_Not yet run. No spike was run as part of the imported documentation package._

<!--docz:findings:end-->

<!--docz:conclusion:start-->
## Conclusion

**Answer:** <!-- Yes / No / Inconclusive -->

Not yet determined. The spike has not been run.

<!--docz:conclusion:end-->

<!--docz:recommendation:start-->
## Recommendation

Run the spike and record the result as described in [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md).

<!--docz:recommendation:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [ADR-0005](../adr/0005-persistence-boundary.md)
- [ADR-0006](../adr/0006-digest-and-identity-policy.md)
- [DESIGN-0003](../design/0003-graph-state-action-cache-and-artifact-storage.md)
- [INV-0003](0003-build-the-three-action-oracle.md)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
