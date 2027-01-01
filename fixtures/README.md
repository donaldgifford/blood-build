# Fixtures

Fixed inputs for the engine's tests and demonstrations. Nothing here is built
in place: a test copies a fixture to a scratch directory first.

## hello

The M1 demonstration from
[IMPL-0003](../docs/impl/0003-m1-local-engine.md): a generator, a C compile
and a link.

| Action | Inputs | Output |
| ------ | ------ | ------ |
| Generate | `gen.sh` | `gen/greeting.h` |
| Compile | `main.c`, `gen/greeting.h` | `obj/main.o` |
| Link | `obj/main.o` | `bin/hello` |

`bb.json` is the manifest `bb build` reads.

`expected/outputs.tsv` is the expected output manifest: one row per output,
with its path, whether it is executable, and the file under `expected/` its
bytes must equal. A `-` means the bytes depend on the host C compiler, so only
the path and the executable bit are checked. Running `bin/hello` must print
`expected/stdout.txt`.
