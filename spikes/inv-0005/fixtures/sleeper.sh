#!/bin/sh
# Start a child that sleeps, leave a partial file in the staging directory, then wait.
# The argument is the sleep length, which also makes the child easy to find.
printf 'partial' > partial.out
sleep "$1" &
printf '%s\n' "$!" > child.pid
: > "$2"
wait
