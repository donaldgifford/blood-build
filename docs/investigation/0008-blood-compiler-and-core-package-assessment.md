---
id: INV-0008
title: "Blood compiler and core package assessment"
status: Concluded
author: Donald Gifford
created: 2026-12-30
---

<!-- markdownlint-disable-file MD025 MD041 -->

# INV-0008: Blood compiler and core package assessment

<!--toc:start-->
<!-- markdownlint-capture -->
<!-- markdownlint-disable MD013 -->
- [Question](#question)
- [Hypothesis](#hypothesis)
- [Context](#context)
- [Approach](#approach)
- [Environment](#environment)
- [Findings](#findings)
  - [What the source establishes](#what-the-source-establishes)
- [Conclusion](#conclusion)
  - [Reuse boundary](#reuse-boundary)
- [Recommendation](#recommendation)
- [References](#references)
<!-- markdownlint-restore -->
<!--toc:end-->

<!--docz:question:start-->
## Question

Does the Blood source at the pinned upstream revision contain anything a build engine could reuse from the compiler's core package, query implementation and persistent store, and where is the boundary?

<!--docz:question:end-->

<!--docz:hypothesis:start-->
## Hypothesis

_Not covered in the imported source document._

<!--docz:hypothesis:end-->

<!--docz:context:start-->
## Context

Source review at [7be318d35b54b3aa3c11fc0e2386181ccc1b8014](https://github.com/anomalyco/blood/tree/7be318d35b54b3aa3c11fc0e2386181ccc1b8014). Findings describe this revision. No compiler run, compatibility test or performance result is implied.

**Triggered by:** RFC-0001

<!--docz:context:end-->

<!--docz:approach:start-->
## Approach

Read the source at the pinned revision: the workspace and core package manifests, the query, cache, identity, store and snapshot modules of `pkg/core`, the compiler map, the compiler workflow, the seed manifest and the license. Nothing was compiled or run.

<!--docz:approach:end-->

<!--docz:environment:start-->
## Environment

| Component | Version / Value |
| --------- | --------------- |
| Upstream Blood revision | [`7be318d`](https://github.com/anomalyco/blood/tree/7be318d35b54b3aa3c11fc0e2386181ccc1b8014) |
| Seed named by the pin | v0.0.28 |
| Method | Source review only |

<!--docz:environment:end-->

<!--docz:findings:start-->
## Findings

### What the source establishes

| Source at the pin | Observation | Consequence |
|---|---|---|
| [Workspace](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/workspace.blood) and [package](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/pkg/core/package.blood) | The upstream workspace loads std first and includes compiler and package members. The core manifest declares the blood_core namespace, local sources and an empty capability list. | A passing test in that workspace cannot establish standalone consumption. |
| [Query](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/pkg/core/query.blood) | A Stage produces outputs through Reads. Observations distinguish absence from a present digest. Product, Phase and Facet use fixed compiler vocabulary. | Borrow observation semantics. Test whether an arbitrary action fits without fake compiler phases. |
| [Cache](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/pkg/core/cache.blood) | cache_key rejects empty read sets, sorts noncanonical observations, folds matching duplicates and rejects conflicting duplicates. judgment checks canonical form. | A command with no data files still needs a tracked tool and specification. Reject malformed persisted evidence. |
| [Identity](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/pkg/core/identity.blood) | ContentDigest, packing and unpacking coexist with definition identifiers. | Keep portable content identity separate from workspace-local identifiers. |
| [Store records](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/pkg/core/store.blood) and [snapshot records](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/pkg/core/snapshot.blood) | Workspace images, ancestry and snapshot identities are represented as values. | These types alone establish no disk transaction, artifact streaming or eviction guarantee. |
| [Compiler map](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/compiler/README.md) | The compiler has distinct query, store_v2 and codec areas. | Trace their dependency closure before proposing extraction. |
| [Compiler workflow](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/docs/compiler-workflow.md) and [seed manifest](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/.github/release/seed.json) | The development entry point is blood.drive.main. This pin names seed v0.0.28 and platform-specific checksums. | Keep compiler and checkout pinned together. |
| [License](https://github.com/anomalyco/blood/blob/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/LICENSE) | The repository root carries the MIT license. | Retain required notices for copied portions and inspect third-party components separately. |

<!--docz:findings:end-->

<!--docz:conclusion:start-->
## Conclusion

**Answer:** Yes, as a candidate only. The pure representation of observations is the strongest immediate candidate for reuse. The query implementation and persistent store remain unverified.

### Reuse boundary

The strongest immediate candidate is the pure representation of observations. A recorded answer can be present but stale. Recheck the complete read set against a consistent snapshot before reuse. If a read escaped tracking, discard reusable evidence for that result. Treat an unknown dependency differently from a known missing path.

<!--docz:conclusion:end-->

<!--docz:recommendation:start-->
## Recommendation

Investigate the [query implementation](https://github.com/anomalyco/blood/tree/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/compiler/query) and [persistent store](https://github.com/anomalyco/blood/tree/7be318d35b54b3aa3c11fc0e2386181ccc1b8014/compiler/store_v2) by tracing one changed source through lookup, validation, recomputation and publication. Record the actual symbol, imported packages, I/O capability, on-disk schema and any compiler-specific types at each boundary. Repeat after killing the process between output creation and index update. These implementation paths remain unverified.

Prefer consuming a small package unchanged. If its closed types force dummy values, keep our own action model and reuse only independently portable helpers. Propose upstream changes only with a second real consumer and conformance tests.

Start the isolated consumer experiment in [INV-0002](0002-consume-bloodcore-outside-the-compiler.md).

<!--docz:recommendation:end-->

<!--docz:references:start-->
## References

- [RFC-0001](../rfc/0001-a-native-polyglot-build-system-in-blood.md)
- [INV-0002](0002-consume-bloodcore-outside-the-compiler.md)
- [ADR-0003](../adr/0003-core-package-consumption.md)
- [Upstream Blood at the pin](https://github.com/anomalyco/blood/tree/7be318d35b54b3aa3c11fc0e2386181ccc1b8014)
- [Documentation index](../README.md)

<!--docz:references:end-->
