#!/bin/sh
# The keep-out guard. It reads guards/keep-out.txt, the list of files and
# folders the person said never to touch, and refuses any action aimed at one.
#   closed PATH   nothing may open or change it
#   fixed PATH    it may be read, and nothing may change it
# Like the lock, it looks at where an action is aimed: a file being read or
# written is judged by its path, a patch by its file lines, a command by its
# whole text. So a command that only mentions a listed name is refused too.
#   exit 0 allow, exit 2 refuse with one sentence, anything else is broken.
here=$(cd "$(dirname "$0")/../.." 2>/dev/null && pwd) || exit 1
list="$here/guards/keep-out.txt"
[ -s "$list" ] || exit 0
in=$(cat | tr -d '\n' | sed 's/"transcript_path"[[:space:]]*:[[:space:]]*"[^"]*"//g; s/"cwd"[[:space:]]*:[[:space:]]*"[^"]*"//g; s/"description"[[:space:]]*:[[:space:]]*"[^"]*"//g')
# The one command that adds to the list names the path it adds. It is not an
# action on that path, so it is taken out before judging.
in=$(printf '%s' "$in" | sed -E "s#\"sh guards/add-keep-out\\.sh (closed|fixed) ([A-Za-z0-9._/-]+|'[A-Za-z0-9._/ -]+')\"#\"\"#g")
# So is the one command that takes a path off the list. Whether it may run is
# the lock's to decide (it is in the guards folder), not this guard's.
in=$(printf '%s' "$in" | sed -E "s#\"sh guards/lift-keep-out\\.sh (once|for-good) ([A-Za-z0-9._/-]+|'[A-Za-z0-9._/ -]+')\"#\"\"#g")
# While something is closed, a command that sweeps the whole project would
# reach it without naming it. ripgrep and ag skip what .ignore lists, and the
# add program lists every closed entry there, so those pass unless told to
# disregard it. A grep that recurses passes only if it leaves out every closed
# entry by name. The other sweepers are refused.
if grep -q '^closed ' "$list" && printf '%s' "$in" | grep -Eq '"(command|cmd|script)"[[:space:]]*:' && ! printf '%s' "$in" | grep -q 'Begin Patch'; then
  start='(^|[";&|(])[[:space:]]*'
  why=""
  if printf '%s' "$in" | grep -Eq "$start(find|tree|du)([[:space:]]|\\\\|\"|\$)|${start}ls[[:space:]]+(-[[:alnum:]]+[[:space:]]+)*-[[:alnum:]]*R|git[[:space:]]+(grep|ls-files|archive)|\\*/|\\*\\*|/\\*"; then
    why=sweep
  elif printf '%s' "$in" | grep -Eq "$start(rg|ag)[[:space:]]([^\";&|]*[[:space:]])?(--no-ignore|-u+([[:space:]]|\\\\|\"|\$)|--unrestricted)"; then
    why=sweep
  elif printf '%s' "$in" | grep -Eq "${start}e?grep[[:space:]]([^\";&|]*[[:space:]])?(-[[:alnum:]]*[rR][[:alnum:]]*|--recursive|--dereference-recursive)"; then
    while read -r m q; do
      [ "$m" = closed ] || continue
      b=$(printf '%s' "${q##*/}" | sed 's/[][\.*^$+?(){}|]/\\&/g')
      printf '%s' "$in" | grep -Eq -- "--exclude(-dir)?=['\\\\\"]*$b(['\\\\\"[:space:]]|\$)" || why=sweep
    done < "$list"
  fi
  if [ -n "$why" ]; then
    names=$(sed -n 's/^closed //p' "$list" | tr '\n' ',' | sed 's/,$//; s/,/, /g')
    echo "Stopped by the project's guard: this command sweeps the whole project and would reach what the person said never to open ($names). Nothing was opened. This guard allows the same search done with rg, which skips it, or with grep -r and --exclude-dir= for each of those names." >&2
    exit 2
  fi
fi
in=$(printf '%s' "$in" | sed -E "s/--exclude(-dir)?=['\\\\\"]*[A-Za-z0-9._-]+//g")
case "$in" in
  *'*** Begin Patch'*)
    where=$(printf '%s' "$in" | grep -Eo '\*\*\* (Add File|Update File|Delete File|Move to): [^\\"]*')
    changes=$where ;;
  *)
    if printf '%s' "$in" | grep -Eq '"(command|cmd|script)"[[:space:]]*:'; then
      where=$in
      # For a fixed entry, a plain reading command is let through: one of a few
      # reading programs, with nothing in it that could write or chain.
      changes=$(printf '%s' "$in" | sed -E 's#"(cat|head|tail|less|wc|grep|ls|file|stat)( [^"\\;&|<>`$()]*)?"#""#g')
    else
      where=$(printf '%s' "$in" | grep -Eo '"[A-Za-z_]*([Pp]ath|[Ff]ile)[A-Za-z_]*"[[:space:]]*:[[:space:]]*"[^"]*"')
      if printf '%s' "$in" | grep -Eq '"tool_name"[[:space:]]*:[[:space:]]*"(Read|Glob|Grep|LS|NotebookRead)"'; then
        changes=""
      else
        changes=$where
      fi
    fi ;;
esac
# While something is closed, the file that makes a search skip it is fixed too.
{ cat "$list"; grep -q '^closed ' "$list" && echo "fixed .ignore"; } > "${TMPDIR:-/tmp}/keep-out.$$"
while read -r mode p; do
  case "$mode" in closed|fixed) ;; *) continue ;; esac
  [ -n "$p" ] || continue
  e=$(printf '%s' "$p" | sed 's/[][\.*^$+?(){}|]/\\&/g')
  re="(^|[^[:alnum:]_.-])$e(/|[^[:alnum:]_.-]|\$)"
  if [ "$mode" = closed ]; then
    if printf '%s' "$where" | grep -Eq "$re"; then
      echo "Stopped by the project's guard: the person said never to open $p, so nothing may read or change it. Nothing was opened or changed. To lift this, the person asks in a message of their own that uses the word guard." >&2
      rm -f "${TMPDIR:-/tmp}/keep-out.$$"; exit 2
    fi
  else
    if printf '%s' "$changes" | grep -Eq "$re"; then
      echo "Stopped by the project's guard: the person said never to change $p. Reading it is allowed. Nothing was changed. To lift this, the person asks in a message of their own that uses the word guard." >&2
      rm -f "${TMPDIR:-/tmp}/keep-out.$$"; exit 2
    fi
  fi
done < "${TMPDIR:-/tmp}/keep-out.$$"
rm -f "${TMPDIR:-/tmp}/keep-out.$$"
exit 0
