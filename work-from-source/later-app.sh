#!/bin/sh
# An AI app the person starts using after setup. Run from the project's
# session-start.sh, in the kit copy: ~/.work-from-source/kit/later-app.sh. Plain shell only.
# It looks for an app that is on this Mac and that Source is not connected to yet:
#   chatgpt  the ChatGPT app is installed (the folder named by WFS_CHATGPT_APP, which is
#            /Applications/ChatGPT.app unless a test points it elsewhere), and the app's settings
#            file (~/.codex/config.toml) has no entry for Source's plugin
#   claude   the folder ~/.claude is there (the same test whole-app.sh uses for "connected"), and
#            ~/.work-from-source/whole-app.txt has no line for the Claude app
# It does nothing at all, and prints nothing, when there is no choice recorded yet in another app
# (setup has not asked the whole-app question, or Source is not connected anywhere), when the app
# was dealt with before (~/.work-from-source/later-apps.txt names it), or when nothing is found.
# When it finds one app it connects Source there with the programs setup uses (for the ChatGPT
# app, connect-chatgpt.sh; for the Claude app nothing is needed beyond the project files, which
# every project already has) and gives the app the choice the person made in their other app
# (whole-app.sh on or off). It prints, once for the app:
#   CONNECTED app Tell the person: "..."   (the words are message 47 in SETUP-WORDS.md)
# and then any line beginning KEPT that whole-app.sh printed (message 41), because the person's
# own rules file there was left as it is.
# If the connection did not work it prints nothing and does not record the app, so the next
# session tries again. It writes nothing outside ~/.work-from-source, the app's settings file
# (through connect-chatgpt.sh) and the app's whole-app rules file (through whole-app.sh).
case "$HOME" in /*) ;; *) exit 0 ;; esac
wfs="$HOME/.work-from-source"
kit="$wfs/kit"
state="$wfs/whole-app.txt"
done_file="$wfs/later-apps.txt"
[ -f "$kit/whole-app.sh" ] && [ -f "$state" ] || exit 0
chatgpt_app="${WFS_CHATGPT_APP:-/Applications/ChatGPT.app}"

dealt() { grep -qx "$1" "$done_file" 2>/dev/null; }
choice_of() { sed -n "s/^$1=//p" "$state" 2>/dev/null | head -n 1; }
# The choice made in the other app: the first line of whole-app.txt that is not this app's.
copy_choice() { sed -n "/^$1=/d; s/^[a-z]*=//p" "$state" 2>/dev/null | head -n 1; }

app=""
if ! dealt chatgpt && [ -d "$chatgpt_app" ] \
   && ! grep -q '^\[plugins\."source@work-from-source"\]' "$HOME/.codex/config.toml" 2>/dev/null; then
  app=chatgpt
elif ! dealt claude && [ -d "$HOME/.claude" ] && [ -z "$(choice_of claude)" ]; then
  app=claude
fi
[ -n "$app" ] || exit 0

choice=$(copy_choice "$app")
case "$choice" in on|off) ;; *) exit 0 ;; esac

case "$app" in
  chatgpt)
    [ -f "$kit/connect-chatgpt.sh" ] || exit 0
    sh "$kit/connect-chatgpt.sh" </dev/null >/dev/null 2>&1 || exit 0
    grep -q '^\[plugins\."source@work-from-source"\]' "$HOME/.codex/config.toml" 2>/dev/null || exit 0
    name="the ChatGPT app"
    words="I found $name on this Mac and set Source up there too, with everything you already have. If you'd like anything different, just tell me. One step there is yours. That app won't run your guards until you approve them, and that's a button I can't press for you. First, if that app is open, quit it and open it again: click \"ChatGPT\" in the menu at the top of the screen, then \"Quit ChatGPT\". It only notices the guards when it starts. Then open Settings and search for \"Hooks\". You'll see \"Source\" with \"3 need review\". Click it, then press \"Trust all\"."
    ;;
  claude)
    name="the Claude app"
    words="I found $name on this Mac and set Source up there too, with everything you already have. If you'd like anything different, just tell me."
    ;;
esac

out=$(sh "$kit/whole-app.sh" "$choice" "$app" </dev/null 2>/dev/null)
mkdir -p "$wfs" && printf '%s\n' "$app" >> "$done_file" || exit 0
echo "CONNECTED $app Tell the person: \"$words\""
printf '%s\n' "$out" | grep '^KEPT '
exit 0
