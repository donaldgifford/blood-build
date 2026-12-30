---
id: INV-0007
title: "Replay a bounded Bazel action graph"
status: Open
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
| Bazel | A pinned version, in a disposable workspace |
| Fixture | A `genrule` writing `hello.txt` |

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
- [ADR-0009](../adr/0009-build-definition-languages.md)
- [ADR-0010](../adr/0010-progressive-bazel-compatibility.md)
- [ADR-0012](../adr/0012-remote-execution-protocol.md)
- [DESIGN-0005](../design/0005-bazel-compatibility-and-differential-testing.md)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
