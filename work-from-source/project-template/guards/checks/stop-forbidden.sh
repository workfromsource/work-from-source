#!/bin/sh
# A sample guard. It reads what the AI is about to do and refuses
# anything that names the protected practice file. Plain shell, no other programs
# needed. Exit code 2 means "refuse"; the reason goes to standard error.
# It is started by guards/before-action.sh, which also leaves the time stamp
# that proves a tool ran the guards.
input=$(cat)
case "$input" in
  *guard-test-forbidden*)
    echo "Stopped by the project's guard: guard-test-forbidden.txt is protected." >&2
    exit 2
    ;;
esac
exit 0
