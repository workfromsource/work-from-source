#!/bin/sh
# Adds one file or folder to the list of things the person said never to
# touch (guards/keep-out.txt). The checking guard guards/checks/keep-out.sh
# reads that list before every action.
#   sh guards/add-keep-out.sh closed PATH   never open it: nothing reads or changes it
#   sh guards/add-keep-out.sh fixed PATH    never change it: reading stays allowed
# PATH is written from the top of the project.
# This is the one guard change an AI makes without the person's message using
# the word guard: it can only add protection. Taking an entry away means
# running guards/lift-keep-out.sh, which the lock on the guards refuses without
# that word.
here=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd) || exit 1
mode=$1
[ $# -gt 0 ] && shift
p=$(printf '%s' "$*" | sed "s/^'//; s/'\$//; s#^\./##; s#/*\$##")
case "$mode" in
  closed|fixed) ;;
  *) echo "Not added: the first word is closed or fixed." >&2; exit 1 ;;
esac
case "$p" in
  ''|.|..|/*|'~'*|*..*) echo "Not added: name a file or folder inside this project." >&2; exit 1 ;;
  *[!A-Za-z0-9._/\ -]*) echo "Not added: the name has a character this list cannot hold." >&2; exit 1 ;;
esac
first=${p%%/*}
case "$first" in
  AGENTS.md|MAP.md|NOTE-FOR-NEXT-TIME.md|check.sh|guards|.[A-Za-z]*)
    echo "Not added: the project's own rules, map, note, guards and connections cannot be closed off." >&2; exit 1 ;;
esac
list="$here/guards/keep-out.txt"
grep -qxF "$mode $p" "$list" 2>/dev/null || echo "$mode $p" >> "$list" || exit 1
# A closed entry is also written into .ignore at the top of the project: the
# search programs that read that file (ripgrep, which both tested apps search
# with, and ag) then skip it, so a search across the whole project does not
# open it. The keep-out guard refuses the sweeping commands that do not read
# .ignore, and refuses any change to .ignore while something is closed.
if [ "$mode" = closed ]; then
  ig="$here/.ignore"
  [ -f "$ig" ] || echo "# Kept by this project's guards: what a search skips. Changed only by guards/add-keep-out.sh and guards/lift-keep-out.sh." > "$ig" || exit 1
  grep -qxF "/$p" "$ig" || echo "/$p" >> "$ig" || exit 1
fi
# Take the fingerprint again of each file changed here that has one (none of them is a kit-owned file
# today: the list and .ignore are the person's own). Silent, and does nothing if the fingerprints are missing.
fp="$HOME/.work-from-source/kit/fingerprint.sh"
[ -f "$fp" ] && sh "$fp" retake "$here" guards/keep-out.txt .ignore </dev/null >/dev/null 2>&1
echo "Added: $mode $p"
exit 0
