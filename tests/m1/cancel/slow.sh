#!/bin/sh
#
# A command that never finishes on its own. It writes part of its output,
# leaves a child asleep, says that it has started, and waits.
#
# Usage: slow.sh OUT
#
# started.path holds the path of the file to create once the child is asleep.
# sleep.seconds holds how long the child sleeps: the test finds the child by it.

set -eu

printf 'partial' > "$1"
sleep "$(cat sleep.seconds)" &
: > "$(cat started.path)"
wait
