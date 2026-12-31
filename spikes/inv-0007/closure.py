"""List the source inputs of a `bazel aquery --output=jsonproto` export.

A source input is a path that some action reads and no action writes. Prints one
path per line, relative to the execution root.

Usage: python3 -I closure.py ACTIONS.json
"""

import json
import sys


def main() -> int:
    with open(sys.argv[1]) as f:
        export = json.load(f)

    fragments = {f["id"]: f for f in export.get("pathFragments", [])}
    artifacts = {a["id"]: a["pathFragmentId"] for a in export.get("artifacts", [])}
    depsets = {d["id"]: d for d in export.get("depSetOfFiles", [])}

    def path(artifact: int) -> str:
        parts = []
        at = artifacts.get(artifact)
        while at:
            parts.append(fragments[at]["label"])
            at = fragments[at].get("parentId")
        return "/".join(reversed(parts))

    def expand(depset: int, seen: set[int]) -> set[int]:
        if depset in seen:
            return set()
        seen.add(depset)
        entry = depsets.get(depset, {})
        found = set(entry.get("directArtifactIds", []))
        for inner in entry.get("transitiveDepSetIds", []):
            found |= expand(inner, seen)
        return found

    read: set[int] = set()
    written: set[int] = set()
    for action in export.get("actions", []):
        seen: set[int] = set()
        for depset in action.get("inputDepSetIds", []):
            read |= expand(depset, seen)
        written |= set(action.get("outputIds", []))

    for p in sorted(path(a) for a in read - written):
        print(p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
