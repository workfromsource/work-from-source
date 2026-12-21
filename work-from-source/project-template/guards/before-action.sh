#!/bin/sh
# Entry point: the one program a tool's adapter starts before the AI acts.
# It runs every checking guard in guards/checks. The first refusal wins.
#   exit 0  allow, nothing printed
#   exit 2  refuse, with one plain sentence on standard error
#   other   a guard broke; the adapter turns this into a refusal
# It names no tool. The adapter passes one word for its tool, which is written
# beside the time as proof that this ran and through which tool.
tool="${1:-unknown}"
here=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd) || exit 1
echo "$(date +%s) $tool" > "$here/.guard-last-ran" 2>/dev/null
input=$(cat)
for g in "$here"/guards/checks/*.sh; do
  [ -f "$g" ] || continue
  reason=$(printf '%s' "$input" | sh "$g" 2>&1 >/dev/null)
  code=$?
  if [ "$code" -eq 2 ]; then echo "$reason" >&2; exit 2; fi
  if [ "$code" -ne 0 ]; then
    echo "Stopped: one of this project's guards is not working ($(basename "$g")), so nothing is let through until it is fixed." >&2
    exit 1
  fi
done
exit 0
