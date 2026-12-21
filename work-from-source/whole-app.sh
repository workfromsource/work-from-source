#!/bin/sh
# The whole-app choice. Run by the AI, from the kit copy:
#   sh "$HOME/.work-from-source/kit/whole-app.sh" on|off|status [chatgpt|claude]
# Plain shell only. Whether Source's rules reach every chat in an app, or only the chats in the
# person's Source projects, is the person's choice. With no app
# name it acts on every app Source is connected to.
#   chatgpt  the app's whole-app rules file, ~/.codex/AGENTS.md, read by every chat on its Codex side
#   claude   the app's user-level rules file, ~/.claude/CLAUDE.md, read by every session on its Code side
#            Both seen in the apps, in a project and outside one. Neither app's ordinary chats read these.
# on      writes the kit's text (whole-app-rules.md) to the app's file, only if there is no such
#         file. A file the person already has is never edited, added to or replaced: it is left
#         exactly as it is and the line KEPT says so.
# off     removes the file only if it is byte for byte the kit's text (the installed kit's or an
#         old kit's, in ~/.work-from-source/old). A file that differs is left, and says so.
# status  one line for each app, facts only.
# The choice is written to ~/.work-from-source/whole-app.txt, one line for each app: app=on or
# app=off. A choice of on that found the person's own file is recorded as off, because the
# rules did not go in.
# Lines printed (the words after "Tell the person:" are in SETUP-WORDS.md, messages 41 to 44):
#   ON app Tell the person: "..."    the file is Source's text now (or already was)
#   OFF app Tell the person: "..."   no whole-app file of Source's is there now
#   KEPT app Tell the person: "..."  on was asked for, the person has their own file, nothing changed
#   LEFT app Tell the person: "..."  off was asked for, the file was changed since, it is left
#   STATUS app choice=on|off|none file=source|theirs|none
#   FAILED app what                  a write that did not check out
#   NOAPP ...                        no app is connected, so nothing was done
case "$HOME" in /*) ;; *) echo "FAILED none There is no home folder to work in. Nothing was changed."; exit 1 ;; esac
wfs="$HOME/.work-from-source"
kit="$wfs/kit"
state="$wfs/whole-app.txt"
text="$kit/whole-app-rules.md"
[ -f "$text" ] || text="$(cd "$(dirname "$0")" && pwd -P)/whole-app-rules.md"
cmd="$1"; only="$2"
case "$cmd" in on|off|status) ;; *) echo "Usage: sh whole-app.sh on|off|status [chatgpt|claude]"; exit 1 ;; esac
case "$only" in ''|chatgpt|claude) ;; *) echo "Usage: sh whole-app.sh on|off|status [chatgpt|claude]"; exit 1 ;; esac
[ -f "$text" ] || { echo "FAILED ${only:-none} The kit's whole-app rules are not there. Nothing was changed."; exit 1; }

app_file() { case "$1" in chatgpt) echo "$HOME/.codex/AGENTS.md" ;; claude) echo "$HOME/.claude/CLAUDE.md" ;; esac; }
side_name() { case "$1" in chatgpt) echo Codex ;; claude) echo Code ;; esac; }
app_name() { case "$1" in chatgpt) echo "the ChatGPT app" ;; claude) echo "the Claude app" ;; esac; }
connected() { # app: Source is connected to it
  case "$1" in
    chatgpt) grep -q '^\[plugins\."source@work-from-source"\]' "$HOME/.codex/config.toml" 2>/dev/null ;;
    claude) [ -d "$HOME/.claude" ] ;;
  esac
}
get_state() { sed -n "s/^$1=//p" "$state" 2>/dev/null | head -n 1; }
set_state() { # app on|off
  mkdir -p "$wfs" || return 1
  { [ -f "$state" ] && grep -v "^$1=" "$state"; printf '%s=%s\n' "$1" "$2"; } > "$state.new.$$" \
    && mv "$state.new.$$" "$state" || { rm -f "$state.new.$$"; return 1; }
}
# 0 when the file is a plain file that is byte for byte the kit's text, or a kept old kit's.
is_ours() {
  [ -f "$1" ] && [ ! -L "$1" ] || return 1
  cmp -s "$text" "$1" && return 0
  for o in "$wfs"/old/*/whole-app-rules.md; do
    [ -f "$o" ] && cmp -s "$o" "$1" && return 0
  done
  return 1
}
file_kind() { f=$(app_file "$1"); if [ ! -e "$f" ] && [ ! -L "$f" ]; then echo none; elif is_ours "$f"; then echo source; else echo theirs; fi; }

do_on() {
  a="$1"; f=$(app_file "$a"); n=$(app_name "$a"); side=$(side_name "$a")
  W_ON="Done. Every chat in $side in $n now follows Source's rules, not only the chats in your Source projects. To go back to only your projects, just tell me."
  W_KEPT="You already have a rules file of your own for $n, so I left it exactly as it is. Source's rules reach only the chats in your Source projects there, and chats outside them follow your own rules alone."
  if [ ! -e "$f" ] && [ ! -L "$f" ]; then
    mkdir -p "$(dirname "$f")" && cp "$text" "$f.new.$$" && mv "$f.new.$$" "$f" 2>/dev/null
    if cmp -s "$text" "$f"; then set_state "$a" on; echo "ON $a Tell the person: \"$W_ON\""
    else rm -f "$f.new.$$"; echo "FAILED $a The rules file could not be written, so nothing was changed."; fi
  elif is_ours "$f"; then
    set_state "$a" on; echo "ON $a Tell the person: \"$W_ON\""
  else
    set_state "$a" off; echo "KEPT $a Tell the person: \"$W_KEPT\""
  fi
}
do_off() {
  a="$1"; f=$(app_file "$a"); n=$(app_name "$a"); side=$(side_name "$a")
  W_OFF="Done. Only the chats in your Source projects follow Source's rules in $n now. Everything else there is as it was. To have them in every chat again, just tell me."
  W_LEFT="Only your Source projects follow Source's rules in $n now, with one exception. The rules file there has been changed since I wrote it, so I left it exactly as it is, and it still applies to every chat in $side."
  if [ ! -e "$f" ] && [ ! -L "$f" ]; then
    set_state "$a" off; echo "OFF $a Tell the person: \"$W_OFF\""
  elif is_ours "$f"; then
    rm -f "$f"
    if [ ! -e "$f" ]; then set_state "$a" off; echo "OFF $a Tell the person: \"$W_OFF\""
    else echo "FAILED $a The rules file could not be taken out."; fi
  else
    set_state "$a" off; echo "LEFT $a Tell the person: \"$W_LEFT\""
  fi
}
do_status() {
  a="$1"; c=$(get_state "$a"); [ -n "$c" ] || c=none
  echo "STATUS $a choice=$c file=$(file_kind "$a")"
}

if [ -n "$only" ]; then apps="$only"
else
  apps=""
  for a in chatgpt claude; do
    if connected "$a" || { [ "$cmd" = status ] && [ -n "$(get_state "$a")" ]; }; then apps="$apps $a"; fi
  done
  if [ -z "$apps" ]; then echo "NOAPP Source is not connected to any app on this Mac. Nothing was changed."; exit 0; fi
fi
for a in $apps; do
  case "$cmd" in on) do_on "$a" ;; off) do_off "$a" ;; status) do_status "$a" ;; esac
done
exit 0
