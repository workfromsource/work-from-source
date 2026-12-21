#!/bin/sh
# Takes one file or folder off the list of things the person said never to
# touch (guards/keep-out.txt), and off the list a search skips (.ignore).
#   sh guards/lift-keep-out.sh once PATH       for this one request: the entry
#                                              goes back by itself when the turn ends
#   sh guards/lift-keep-out.sh for-good PATH   for good: only when the person's own
#                                              message said "for good"
# It lives in the guards folder, so the lock lets it run only in a turn where
# the person's own message used the word guard. Whether that message also said
# "for good" is read from the lock's ticket, which the message entry point
# writes; this program does not take the AI's word for it.
here=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd) || exit 1
mode=$1
[ $# -gt 0 ] && shift
p=$(printf '%s' "$*" | sed "s/^'//; s/'\$//; s#^\./##; s#/*\$##")
case "$mode" in
  once|for-good) ;;
  *) echo "Not lifted: the first word is once or for-good." >&2; exit 1 ;;
esac
[ -n "$p" ] || { echo "Not lifted: name the file or folder." >&2; exit 1; }
list="$here/guards/keep-out.txt"; ig="$here/.ignore"; paused="$here/guards/keep-out-paused.txt"
if ! grep -qxF -e "closed $p" -e "fixed $p" "$list" 2>/dev/null; then
  echo "Not lifted: $p is not on the list." >&2; exit 1
fi
if [ "$mode" = for-good ]; then
  ticket="$HOME/.source-unlock/$(printf '%s' "$here" | cksum | cut -d' ' -f1)"
  if ! grep -q ' for-good$' "$ticket" 2>/dev/null; then
    echo "Not lifted for good: the person's message did not say \"for good\". It can be lifted for this one request with: sh guards/lift-keep-out.sh once $p" >&2
    exit 1
  fi
else
  grep -xF -e "closed $p" -e "fixed $p" "$list" >> "$paused" || exit 1
fi
grep -vxF -e "closed $p" -e "fixed $p" "$list" > "$list.new"; mv "$list.new" "$list" || exit 1
if [ -f "$ig" ]; then
  grep -vxF -e "/$p" "$ig" > "$ig.new"; mv "$ig.new" "$ig" || exit 1
  grep -qv '^#' "$ig" || rm -f "$ig"
fi
[ -s "$list" ] || rm -f "$list"
# Take the fingerprint again of each file changed here that has one (none of them is a kit-owned file
# today: the list and .ignore are the person's own). Silent, and does nothing if the fingerprints are missing.
fp="$HOME/.work-from-source/kit/fingerprint.sh"
[ -f "$fp" ] && sh "$fp" retake "$here" guards/keep-out.txt .ignore </dev/null >/dev/null 2>&1
[ "$mode" = once ] && echo "Lifted for this request: $p" || echo "Lifted for good: $p"
exit 0
