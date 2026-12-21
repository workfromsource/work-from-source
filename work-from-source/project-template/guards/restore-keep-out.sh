#!/bin/sh
# Puts back every entry that was lifted for one request
# (guards/keep-out-paused.txt). The end-of-turn entry point runs it, and so
# does the message entry point, in case a turn ended without its end being
# seen. It prints nothing and always ends with exit code 0.
here=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd) || exit 0
paused="$here/guards/keep-out-paused.txt"
[ -f "$paused" ] || exit 0
while read -r mode p; do
  case "$mode" in closed|fixed) sh "$here/guards/add-keep-out.sh" "$mode" "$p" >/dev/null 2>&1 ;; esac
done < "$paused"
rm -f "$paused"
# Take the fingerprint again of each file changed here that has one (none of them is a kit-owned file
# today: the list and .ignore are the person's own). Silent, and does nothing if the fingerprints are missing.
fp="$HOME/.work-from-source/kit/fingerprint.sh"
[ -f "$fp" ] && sh "$fp" retake "$here" guards/keep-out.txt .ignore </dev/null >/dev/null 2>&1
exit 0
