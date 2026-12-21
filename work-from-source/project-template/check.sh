#!/bin/sh
# Check program. Prints one line per part of setup, PASS or NOT YET.
# The person is shown these lines as printed.
cd "$(dirname "$0")" || exit 1
say() { if [ "$1" = 0 ]; then echo "PASS  $2"; else echo "NOT YET  $3"; fi; }
[ -s AGENTS.md ]; say $? "Your rules are in place" "Your rules aren't in place yet. Nothing is lost."
[ -s MAP.md ] && [ -s NOTE-FOR-NEXT-TIME.md ]; say $? "Your project folder is set up" "Your project folder isn't set up yet. Nothing is lost."
git rev-parse --verify -q HEAD >/dev/null 2>&1; say $? "Every change is being recorded" "Changes aren't being recorded yet. Your files are safe on this Mac."
# The app runs the guard before every command, this one included. If it did, the stamp is seconds old.
now=$(date +%s); last=$(cut -d" " -f1 .guard-last-ran 2>/dev/null); last=${last:-0}
age=$((now - last))
[ "$age" -ge 0 ] && [ "$age" -le 20 ]; say $? "Your guards ran just now" "Your guards aren't running in this app yet. Your rules still apply."
if git remote get-url origin >/dev/null 2>&1 && GIT_TERMINAL_PROMPT=0 git ls-remote -q origin </dev/null >/dev/null 2>&1; then
  echo "PASS  Your private copy on GitHub is connected"
else
  echo "NOT YET  Your private copy on GitHub isn't connected yet. Nothing is lost. Everything is safe on this Mac."
fi
# Every file the kit owns in this project against its fingerprint. Nothing is put back here.
fp="$HOME/.work-from-source/kit/fingerprint.sh"
changed=none; [ -f "$fp" ] && changed=$(sh "$fp" status "$(pwd -P)" </dev/null 2>/dev/null)
if [ "$changed" = none ]; then
  echo "NOT YET  Your guards and connection files have no fingerprints yet. Nothing is lost."
elif [ -z "$changed" ]; then
  echo "PASS  Your guards and connection files are the ones that were set up"
else
  printf '%s\n' "$changed" | while read -r state f; do
    if [ "$state" = missing ]; then echo "FAIL  $f is missing"; else echo "FAIL  $f was changed since it was set up"; fi
  done
fi
# Not shown to the person: whether each connection
# says which app version it was tested with. The result goes to SETUP-LOG.md for the AI.
rm -f "$HOME/.work-from-source/setup-under-way" # the test drive ends with this program, and setup with it
n=0; bad=0; for r in .[a-z]*/source-adapter-record.txt; do [ -f "$r" ] || continue; n=$((n+1)); grep -q '^Tested with version: [0-9]' "$r" && grep -q '^Tested on: ' "$r" || bad=$((bad+1)); done
if [ "$n" -ge 1 ] && [ "$bad" = 0 ]; then v="every connection ($n) says which app version it was tested with"; else v="a connection does not say which app version it was tested with ($bad of $n)"; fi
echo "$(date '+%Y-%m-%d %H:%M') check: $v" >> SETUP-LOG.md 2>/dev/null
exit 0
