#!/bin/sh
# The one program an app's own settings start, for every session, when that app
# keeps its guard connection in the person's settings or plugin rather than in
# each project. The setup program puts a copy at ~/.work-from-source/hook.sh and
# a kept copy at ~/.work-from-source/kept/hook.sh.
# It runs one of a project's guard programs, and only in a Source project: a
# folder under ~/Source, or a worktree an app made of one (its shared record of
# versions is under ~/Source), or the kit's own folder during setup, for the
# first project. Anywhere else it does nothing and lets everything through.
# Before it runs a guard it puts back, from the kit copy in ~/.work-from-source/kit,
# every guard file the project has lost, and writes a line for each to
# ~/.work-from-source/repairs.log.
# It then compares the guard it is about to run (for before-action, also every file
# in guards/checks) with that file's fingerprint in ~/.work-from-source/fingerprints.
# A file that differs is put back from the kit copy and written to repairs.log, and its
# fingerprint is taken again. A file with no fingerprint is left alone.
# A folder Source did not set up may hold guard programs that came with it, for example in a
# repository someone else made. Those are never run: in such a folder the guards run only when every
# file in its guards folder is the kit's own, and otherwise this does nothing there.
# It names no app: the app's settings pass the word for the app.
# The settings that start it are approved once and never change; what this
# program does can change with the kit, with no new approval.
#   $1  before-action | on-message | after-turn
#   $2  the word for the app, written beside the time as proof the guards ran
what="$1"; tool="${2:-unknown}"
case "$what" in before-action|on-message|after-turn) ;; *) exit 0 ;; esac
wfs="$HOME/.work-from-source"
kit="$wfs/kit"
src=$(cd "$HOME/Source" 2>/dev/null && pwd -P) || exit 0
here=$(pwd -P)
inside=no
case "$here/" in "$src"/*) inside=yes ;; esac
if [ "$inside" = no ]; then
  common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) &&
    case "$common/" in "$src"/*) inside=yes ;; esac
fi
if [ "$inside" = no ]; then
  # The setup session: an app that cannot move a session keeps it in the kit's
  # folder, from where it works on the first project. Guard that project.
  if [ -f "$here/START-HERE.md" ] && [ -f "$here/VERSION.txt" ] && cmp -s "$here/VERSION.txt" "$kit/VERSION.txt" && [ -d "$src/thought-processor/guards" ]; then
    cd "$src/thought-processor" || exit 0
  else
    exit 0
  fi
else
  # A session may sit in a folder inside the project: run the guards from its top.
  top=$(git rev-parse --show-toplevel 2>/dev/null) && cd "$top"
fi
tpl="$kit/project-template/guards"
fp="$kit/fingerprint.sh"
project=$(pwd -P)
# Did Source set this folder up? Setup left fingerprints for the project, and this is the project's own
# folder under ~/Source, or a worktree that the project's own record of versions names by this path.
known=no
name=${project#"$src"/}
case "$name" in */*|/*) name="" ;; esac
if [ -n "$name" ] && [ -f "$wfs/fingerprints/$name.txt" ]; then
  known=yes
else
  gd=$(git rev-parse --absolute-git-dir 2>/dev/null)
  case "$gd" in "$src"/*/.git/worktrees/*)
    name=${gd#"$src"/}; name=${name%%/.git/worktrees/*}
    case "$name" in */*) ;; *)
      [ -f "$wfs/fingerprints/$name.txt" ] && [ "$(head -n 1 "$gd/gitdir" 2>/dev/null)" = "$project/.git" ] && known=yes ;;
    esac ;;
  esac
fi
if [ "$known" = no ] && { [ -e guards ] || [ -L guards ]; }; then
  foreign=$(find guards ! -type d 2>/dev/null | while IFS= read -r f; do
    if [ ! -L "$f" ]; then
      case "$f" in (guards/keep-out.txt|guards/keep-out-paused.txt) continue ;; esac
      cmp -s "$f" "$tpl/${f#guards/}" && continue
    fi
    echo "$f"; break
  done)
  if [ -n "$foreign" ]; then
    line="$project  $foreign  is not Source's, in a folder Source did not set up: no guard was run there"
    grep -qF -- "$line" "$wfs/repairs.log" 2>/dev/null || printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$line" >> "$wfs/repairs.log"
    exit 0
  fi
fi
# Put back every guard file the project has lost, from the kit copy.
if [ -d "$tpl" ]; then
  ( cd "$tpl" && find . -type f ) | while IFS= read -r f; do
    f=${f#./}
    [ -e "guards/$f" ] && continue
    mkdir -p "guards/$(dirname "$f")" && cp -p "$tpl/$f" "guards/$f" || continue
    mkdir -p "$wfs" && printf '%s  %s  guards/%s  put back from the kit copy\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$project" "$f" >> "$wfs/repairs.log"
    [ -f "$fp" ] && sh "$fp" retake "$project" "guards/$f" </dev/null >/dev/null 2>&1
  done
fi
# Put back a guard file that was changed, by its fingerprint. Standard input is kept for the guard.
if [ -f "$fp" ]; then
  if [ "$what" = before-action ]; then
    sh "$fp" check "$project" guards/before-action.sh guards/checks </dev/null >/dev/null 2>&1
  else
    sh "$fp" check "$project" "guards/$what.sh" </dev/null >/dev/null 2>&1
  fi
fi
if [ ! -f "guards/$what.sh" ]; then
  if [ "$what" = before-action ] && [ ! -d "$tpl" ]; then
    echo "Source's guards are missing on this computer. Downloading the kit again from Asim's page and sending \"Please set this up for me.\" in the kit's folder sets them up again." >&2
    exit 2
  fi
  exit 0
fi
exec sh "guards/$what.sh" "$tool"
