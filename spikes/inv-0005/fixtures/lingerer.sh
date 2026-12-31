#!/bin/sh
# Exit zero at once and leave a child behind that holds the output pipes open.
sleep "$1" &
printf 'done\n'
exit 0
