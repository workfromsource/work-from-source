#!/bin/sh
# The lock on the guards. It refuses any action aimed at the guards folder, at
# the files that connect the guards to an app, or at the unlock ticket, unless
# the person's own message this turn asked for a guard change (the entry point
# guards/on-message.sh leaves a ticket when it did).
# It looks at where an action is aimed, not at what a note says: a file being
# written is judged by its path, a patch by its file lines, a command by its
# whole text. A description a tool attaches to a command is not part of the
# command and is left out, so a command described as "check the guards" passes.
#   exit 0 allow, exit 2 refuse with one sentence, anything else is broken.
here=$(cd "$(dirname "$0")/../.." 2>/dev/null && pwd) || exit 1
ticket="$HOME/.source-unlock/$(printf '%s' "$here" | cksum | cut -d' ' -f1)"
[ -f "$ticket" ] && exit 0
in=$(cat | tr -d '\n' | sed 's/"transcript_path"[[:space:]]*:[[:space:]]*"[^"]*"//g; s/"cwd"[[:space:]]*:[[:space:]]*"[^"]*"//g; s/"description"[[:space:]]*:[[:space:]]*"[^"]*"//g')
# One command is let through with no ticket: the one that adds a file or folder
# to the keep-out list. It can only add protection. It must be the whole command, with nothing chained to it.
in=$(printf '%s' "$in" | sed -E "s#\"sh guards/add-keep-out\\.sh (closed|fixed) ([A-Za-z0-9._/-]+|'[A-Za-z0-9._/ -]+')\"#\"\"#g")
# Which files connect the guards to an app is not written here: no guard names a
# maker. Each connection's own record (source-adapter-record.txt, in a folder at
# the top of the project) lists the paths to lock, and the lock reads them.
tail='(\\?"|[[:space:]]|$)'
conn=""
for r in "$here"/.[a-zA-Z]*/source-adapter-record.txt; do
  [ -f "$r" ] || continue
  for f in $(sed -n 's/^Locked paths of this connection: //p' "$r"); do
    e=$(printf '%s' "$f" | sed 's/[][\.*^$+?(){}|]/\\&/g')
    conn="$conn|$e"
    case "$f" in */*) d=$(printf '%s' "${f%%/*}" | sed 's/[][\.*^$+?(){}|]/\\&/g'); conn="$conn|$d$tail" ;; esac
  done
done
P='((^|[^[:alnum:]_-])guards(/|\\?"|[[:space:]]|$)'"$conn"'|source-adapter-record|source-unlock)'
case "$in" in
  *'*** Begin Patch'*)
    where=$(printf '%s' "$in" | grep -Eo '\*\*\* (Add File|Update File|Delete File|Move to): [^\\"]*') ;;
  *)
    if printf '%s' "$in" | grep -Eq '"(command|cmd|script)"[[:space:]]*:'; then
      where=$in
    else
      where=$(printf '%s' "$in" | grep -Eo '"[A-Za-z_]*([Pp]ath|[Ff]ile)[A-Za-z_]*"[[:space:]]*:[[:space:]]*"[^"]*"')
    fi ;;
esac
printf '%s' "$where" | grep -Eq "$P"
case "$?" in
  0) echo "Stopped by the project's guard: the guards change only on the person's own word, and this turn's message did not ask for a guard change. Nothing was changed. If the person wants one, they ask in a message of their own that uses the word guard." >&2
     exit 2 ;;
  1) exit 0 ;;
  *) exit 1 ;;
esac
