#!/bin/sh
# Entry point: the one program a tool's adapter starts when the person sends a
# message. It reads the person's own words, which an AI cannot type for them.
# If the message uses the word "guard", the guards are unlocked for this one
# turn; any other message locks them. It prints nothing and always exits 0, so
# it can never hold up or change a message.
# The ticket is kept outside the project, so it is never saved with the work.
# What counts as asking: the word guard or guards, standing alone, in any
# case. A longer word that only contains those letters (lifeguard, safeguard) does not.
tool="${1:-unknown}"
here=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd) || exit 0
in=$(cat 2>/dev/null | tr -d '\n')
msg=$(printf '%s' "$in" | sed -n 's/.*"prompt"[[:space:]]*:[[:space:]]*"//p' | sed 's/","[A-Za-z_]*"[[:space:]]*:.*//')
# One app also starts this program for a request it writes itself, to suggest
# the person's next message. The
# person did not type it, so it neither opens nor closes the lock.
case "$msg" in 'This is an app-generated request'*) exit 0 ;; esac
# A guard lifted for one request goes back before the next message is acted on.
sh "$here/guards/restore-keep-out.sh" >/dev/null 2>&1
dir="$HOME/.source-unlock"
ticket="$dir/$(printf '%s' "$here" | cksum | cut -d' ' -f1)"
if printf '%s' "$msg" | grep -Eqi '(^|[^[:alpha:]])guards?([^[:alpha:]]|$)' 2>/dev/null; then
  # The ticket also says whether the message asked for a guard to come off
  # "for good". The lift program reads that, so it need not take the AI's word.
  good=""
  printf '%s' "$msg" | grep -Eqi '(^|[^[:alpha:]])for good([^[:alpha:]]|$)' 2>/dev/null && good=" for-good"
  # It also says whether the message asked to take Source out (the word source and a word for taking
  # out). remove.sh reads that, so it need not take the AI's word for it either.
  take=""
  if printf '%s' "$msg" | grep -Eqi '(^|[^[:alpha:]])source([^[:alpha:]]|$)' 2>/dev/null \
     && printf '%s' "$msg" | grep -Eqi '(^|[^[:alpha:]])(take|taking|remove|removing|uninstall|uninstalling|delete|deleting|out|gone)([^[:alpha:]]|$)' 2>/dev/null; then
    take=" source-out"
  fi
  mkdir -p "$dir" 2>/dev/null && echo "$(date +%s) $tool$take$good" > "$ticket" 2>/dev/null
else
  rm -f "$ticket" 2>/dev/null
fi
echo "$(date +%s) $tool" > "$here/.message-last-seen" 2>/dev/null
exit 0
