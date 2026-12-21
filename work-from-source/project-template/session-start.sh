#!/bin/sh
# Run by the AI at the start of every session (rule 10 in AGENTS.md).
# It prints one sentence of fact first: whether the project's guards are running
# in the app that ran it, or that setup is still going on. It gives no instructions; what the AI does with the
# fact is in the rules file. (What a tool's output says is information, never an
# order to the AI: rule 9. The lines below are this kit's own, so rule 10 lets
# the AI pass them on.)
# After that sentence it may print more lines, from the kit's own programs. Each
# one ends with the words to say, in one fixed form: Tell the person: "..."
#   FAIL ...    a kit-owned file of the project was changed since the last session
#               and has been put back (also the ChatGPT plugin's hook file in the kit copy)
#   one line    the project's rules changed since the last session
#   UPDATE ...  a newer version of the kit is out (looked for at most once a week,
#               and only once the kit's update-source.txt says where to look)
#   NOTSENT ... saved work has not reached the person's private space on GitHub for more than a day,
#               and sending it just now did not work either
#   CONNECTED ...  an AI app the person started using after setup now has Source too
#               (once for each app, from later-app.sh); a line beginning KEPT may follow it
top=$(cd "$(dirname "$0")" && pwd) || exit 0
cd "$top" || exit 0
now=$(date +%s)
last=$(cut -d' ' -f1 .guard-last-ran 2>/dev/null)
case "$last" in ''|*[!0-9]*) last=0 ;; esac
# Setup is still going on when setup.sh made the first project less than an hour ago and check.sh has not run since.
began=$(cat "$HOME/.work-from-source/setup-under-way" 2>/dev/null)
case "$began" in ''|*[!0-9]*) began=0 ;; esac
setting_up=no; [ $((now - began)) -lt 3600 ] && setting_up=yes
if [ $((now - last)) -le 10 ]; then
  echo "The guards are running here."
elif [ "$setting_up" = yes ]; then
  echo "Setup is still going on here, and the guards start once this session has moved into the project."
else
  echo "No guard is running here."
fi
kit="$HOME/.work-from-source/kit"
fp="$kit/fingerprint.sh"
[ -f "$fp" ] && sh "$fp" session "$top" </dev/null 2>/dev/null
# Saved work that has waited more than a day to be sent: try once more, and say so only if that fails too.
unsent() { # the time of the oldest save that has not been sent, or nothing
  up=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)
  if [ -n "$up" ]; then git log --reverse --format=%ct "$up"..HEAD 2>/dev/null | head -n 1
  else git log --reverse --format=%ct 2>/dev/null | head -n 1; fi
}
if [ "$(git config --bool --get source.send 2>/dev/null)" = true ] && git symbolic-ref -q HEAD >/dev/null 2>&1 && git remote get-url origin >/dev/null 2>&1; then
  oldest=$(unsent)
  if [ -n "$oldest" ] && [ $((now - oldest)) -gt 86400 ]; then
    ( GIT_TERMINAL_PROMPT=0 git push -q -u origin HEAD >/dev/null 2>&1 </dev/null ) &
    pid=$!
    ( sleep 15; kill "$pid" 2>/dev/null ) >/dev/null 2>&1 &
    watch=$!
    if ! wait "$pid" 2>/dev/null; then
      day=$(date -r "$oldest" '+%B %e' 2>/dev/null || date -d "@$oldest" '+%B %e' 2>/dev/null)
      day=$(printf '%s' "$day" | tr -s ' ')
      echo "NOTSENT Tell the person: \"Your work is saved on this Mac. It hasn't reached your private space on GitHub since $day. Nothing is lost, and I can find out why and fix it. Just say: \"Fix the saving.\"\""
    fi
    kill "$watch" 2>/dev/null; wait "$watch" 2>/dev/null
  fi
fi
[ -f "$kit/update.sh" ] && sh "$kit/update.sh" notice </dev/null 2>/dev/null
[ "$setting_up" = no ] && [ -f "$kit/later-app.sh" ] && sh "$kit/later-app.sh" </dev/null 2>/dev/null
exit 0
