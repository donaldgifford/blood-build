#!/bin/sh
# Write N bytes to stdout and N bytes to stderr at the same time.
n="$1"
head -c "$n" /dev/zero | tr '\0' 'o' &
head -c "$n" /dev/zero | tr '\0' 'e' >&2 &
wait
