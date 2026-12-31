"""Summarize the raw rows of INV-0006 and check them against the acceptance rules.

Usage: python3 -I summarize.py RAW.tsv SUMMARY.tsv CHECKS.tsv
Exits 1 when any check fails.
"""

import csv
import statistics
import sys
from collections import defaultdict


def main() -> int:
    raw_path, summary_path, checks_path = sys.argv[1:4]
    with open(raw_path, newline="") as f:
        rows = list(csv.DictReader(f, delimiter="\t"))

    checks: list[tuple[str, str, str]] = []

    def check(name: str, bad: list[str], total: int) -> None:
        verdict = "ok" if not bad else "FAIL: " + "; ".join(bad[:3])
        checks.append((name, str(total), verdict))

    def label(r: dict[str, str]) -> str:
        return f"{r['family']}/{r['nodes']}/w{r['workers']}/{r['mode']}"

    checked = [r for r in rows if r["mode"] in ("plain", "costs", "exec")]
    check("Output equals the serial reference", [label(r) for r in checked if r["matches_serial"] != "true"], len(checked))
    check("Dependencies finish before dependents", [label(r) for r in rows if r["ordered"] != "true"], len(rows))
    check("In-flight never exceeds the worker count", [label(r) for r in rows if int(r["peak_flight"]) > int(r["workers"])], len(rows))

    digests: dict[tuple[str, str, str], set[str]] = defaultdict(set)
    for r in rows:
        if r["mode"] in ("plain", "lean", "costs"):
            digests[(r["family"], r["nodes"], r["work"])].add(r["digest"])
    check("One digest per graph across worker counts and trials", ["/".join(k) for k, v in digests.items() if len(v) != 1], len(digests))

    plain = [r for r in rows if r["mode"] == "plain"]
    check("Leaf edit matches the serial reference", [label(r) for r in plain if r["leaf_verdict"] != "ok"], len(plain))
    check("Root edit matches the serial reference", [label(r) for r in plain if r["root_verdict"] != "ok"], len(plain))
    check("Root edit runs every node", [label(r) for r in plain if r["root_ran"] != r["nodes"]], len(plain))

    def within(r: dict[str, str]) -> bool:
        return (
            int(r["peak_cpu"]) <= int(r["cpu_cap"])
            and int(r["peak_mem"]) <= int(r["mem_cap"])
            and int(r["seen_peak_cpu"]) <= int(r["cpu_cap"])
            and int(r["seen_peak_mem"]) <= int(r["mem_cap"])
        )

    costed = [r for r in rows if r["mode"] in ("costs", "oversize")]
    check("Reservations never exceed capacity", [label(r) for r in rows if not within(r)], len(rows))
    check("Costed runs reserve memory", [label(r) for r in costed if int(r["peak_mem"]) == 0], len(costed))

    def drained(r: dict[str, str]) -> bool:
        return r["left_cpu"] == "0" and r["left_mem"] == "0" and r["left_flight"] == "0"

    check("Permits return and nothing is left in flight", [label(r) for r in rows if not drained(r)], len(rows))

    fail = [r for r in rows if r["mode"] == "fail"]
    check("A failing node fails once and stops its dependents", [label(r) for r in fail if r["failed"] != "1" or int(r["ran"]) >= int(r["nodes"])], len(fail))
    over = [r for r in rows if r["mode"] == "oversize"]
    check("An oversized request is rejected, not waited on", [label(r) for r in over if r["rejected"] != "1" or int(r["ran"]) >= int(r["nodes"])], len(over))
    cancel = [r for r in rows if r["mode"] == "cancel"]

    def cancelled(r: dict[str, str]) -> bool:
        n, ran = int(r["nodes"]), int(r["ran"])
        return n // 4 <= ran <= n // 4 + int(r["workers"])

    check("Cancellation stops within one node per worker", [label(r) for r in cancel if not cancelled(r)], len(cancel))

    with open(checks_path, "w", newline="") as f:
        w = csv.writer(f, delimiter="\t", lineterminator="\n")
        w.writerow(["check", "rows", "verdict"])
        w.writerows(checks)

    groups: dict[tuple[str, ...], list[dict[str, str]]] = defaultdict(list)
    for r in rows:
        groups[(r["family"], r["nodes"], r["edges"], r["workers"], r["work"], r["mode"])].append(r)

    def med(rs: list[dict[str, str]], col: str) -> str:
        return f"{statistics.median(float(r[col]) for r in rs):.3f}"

    with open(summary_path, "w", newline="") as f:
        w = csv.writer(f, delimiter="\t", lineterminator="\n")
        w.writerow(
            ["family", "nodes", "edges", "workers", "work", "mode", "trials", "generate_ms", "serial_ms", "build_ms", "build_min_ms", "build_max_ms",
             "validate_ms", "leaf_dirty", "leaf_invalidate_ms", "leaf_recover_ms", "root_invalidate_ms", "root_recover_ms", "ran", "peak_flight", "peak_kb"]
        )
        for key, rs in groups.items():
            builds = [float(r["build_ms"]) for r in rs]
            w.writerow(
                [*key, len(rs), med(rs, "generate_ms"), med(rs, "serial_ms"), med(rs, "build_ms"), f"{min(builds):.3f}", f"{max(builds):.3f}",
                 med(rs, "validate_ms"), rs[0]["leaf_dirty"], med(rs, "leaf_invalidate_ms"), med(rs, "leaf_recover_ms"), med(rs, "root_invalidate_ms"),
                 med(rs, "root_recover_ms"), rs[0]["ran"], max(int(r["peak_flight"]) for r in rs), max(int(r["peak_kb"]) for r in rs)]
            )

    return 1 if any(v != "ok" for _, _, v in checks) else 0


if __name__ == "__main__":
    sys.exit(main())
