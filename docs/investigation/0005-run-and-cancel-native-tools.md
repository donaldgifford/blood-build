---
id: INV-0005
title: "Run and cancel native tools"
status: Open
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
| Host | A host with a C compiler; the host toolchain is recorded as a local dependency |
| Fixtures | Trusted fixtures only |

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
- [ADR-0011](../adr/0011-native-interoperability.md)
- [DESIGN-0004](../design/0004-scheduling-process-execution-and-isolation.md)
- [IMPL-0001](../impl/0001-phase-zero-feasibility-spikes.md)
- [Documentation index](../README.md)

<!--docz:references:end-->
