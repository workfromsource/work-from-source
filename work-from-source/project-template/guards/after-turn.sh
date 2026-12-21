#!/bin/sh
# Entry point: the one program a tool's adapter starts when the AI finishes a
# turn. It runs every program in guards/turn-end, the saving guard among them.
# It prints nothing and always exits 0, so it can never stop or hold up a turn.
# Whatever reply a tool wants at this moment is added by that tool's adapter.
tool="${1:-unknown}"
here=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd) || exit 0
cd "$here" 2>/dev/null || exit 0
echo "$(date +%s) $tool" > .turn-end-last-ran 2>/dev/null
# The turn is over: lock the guards again (see guards/on-message.sh).
rm -f "$HOME/.source-unlock/$(printf '%s' "$here" | cksum | cut -d' ' -f1)" 2>/dev/null
# A guard lifted for one request goes back now, before the work is saved.
sh guards/restore-keep-out.sh >/dev/null 2>&1
for g in guards/turn-end/*.sh; do
  [ -f "$g" ] && sh "$g" </dev/null >/dev/null 2>&1
done
exit 0
