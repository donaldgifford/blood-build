#!/bin/sh
#
# The generator of the hello fixture. It writes a C header that main.c
# includes.
#
# Usage: gen.sh OUT
#
# It uses shell builtins only, so it runs with an empty PATH.

set -eu

if [ "$#" -ne 1 ]; then
  echo "usage: gen.sh OUT" >&2
  exit 2
fi

printf '%s\n' \
  '#ifndef GREETING_H' \
  '#define GREETING_H' \
  '#define GREETING "hello from blood-build"' \
  '#endif' > "$1"
