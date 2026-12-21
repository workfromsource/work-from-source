#!/bin/sh
# The removal program. Run by the AI, from the kit copy: ~/.work-from-source/kit/remove.sh.
# Plain shell only. It takes Source out of this Mac and leaves every project, its files, its
# saved versions and its private copy on GitHub. It is a program, so it does the same every time.
#   plan    print what would go and what stays, one line each. Changes nothing.
#   (none)  do it.
# It runs only when the person's own latest message asked to take Source out and used the word
# "guard": the same lock the guards use (guards/on-message.sh leaves a ticket in ~/.source-unlock
# only for such a message, and the ticket is gone when the turn ends). It does not take the AI's word:
# it takes no argument that opens the lock. When the lock is closed it prints one REFUSED line and
# changes nothing.
# What goes, in every project under ~/Source that Source set up (it has a fingerprints file):
#   the kit's files (the guards and their checks, check.sh, session-start.sh, the files that connect
#   an app, the save check on the project's history if one is installed in .git/hooks), where each
#   is still the kit's own text; the rules files (AGENTS.md, CLAUDE.md) where they are still the kit's
#   text. A tailored AGENTS.md is renamed rules-kept.md, which no app reads. The person's guard list
#   (guards/keep-out.txt and its paused copy) is theirs: it is kept as rules-kept-keep-out.txt if it
#   has entries. MAP.md, NOTE-FOR-NEXT-TIME.md, SETUP-LOG.md and every other file stay. Each project
#   gets one commit, "Work from Source taken out", so its history keeps everything.
# Outside the projects: the two entries Source added to the ChatGPT app's settings file
# (~/.codex/config.toml), each app's whole-app rules file (~/.codex/AGENTS.md, ~/.claude/CLAUDE.md)
# only if it is still exactly Source's, and last ~/.work-from-source. The person's own hooks file, GitHub and any setting the person
# chose are never touched.
# Lines it prints:
#   GOES project path            a file that would go (or went)
#   RENAMED project from to      a file kept under a new name
#   LEFT project path why        a file left as it is
#   PROJECT project ...          the summary of one project (when it is done)
#   OUT what                     something outside the projects
#   STAYS what                   what stays
#   REFUSED Tell the person: "..."   the lock is closed
#   DONE Tell the person: "..."      finished
case "$HOME" in /*) ;; *) echo "REFUSED There is no home folder to work in. Nothing was changed."; exit 1 ;; esac
wfs="$HOME/.work-from-source"
kit="$wfs/kit"
SOURCE="$HOME/Source"
unlock="$HOME/.source-unlock"
cfg="$HOME/.codex/config.toml"
cmd="$1"
case "$cmd" in plan|"") ;; *) echo "Usage: sh remove.sh [plan]"; exit 1 ;; esac

WORDS_REFUSED='Source stays for now. It only comes out when your own message says the word "guard", so I never have to guess what you meant. Just say: "Take Source and its guards out."'
WORDS_DONE="Done. I took Source out of your apps and your projects. Your files, your saved versions and your private copy on GitHub are all still here. No guard stops me now, and your work won't save by itself anymore."

# ---------------------------------------------------------------- the lock
# Open when a ticket from the person's own message says both guard (a ticket exists only then) and
# that the message asked to take Source out, is fresh, and belongs to a project under ~/Source.
lock_open() {
  now=$(date +%s)
  for p in "$SOURCE"/*/; do
    p=${p%/}; [ -d "$p" ] || continue
    for q in "$(cd "$p" 2>/dev/null && pwd)" "$(cd "$p" 2>/dev/null && pwd -P)"; do
      [ -n "$q" ] || continue
      t="$unlock/$(printf '%s' "$q" | cksum | cut -d' ' -f1)"
      [ -f "$t" ] || continue
      read -r ts rest < "$t" || continue
      case "$ts" in ''|*[!0-9]*) continue ;; esac
      [ "$ts" -le $((now + 5)) ] && [ $((now - ts)) -le 7200 ] || continue
      case " $rest " in *" source-out "*) return 0 ;; esac
    done
  done
  return 1
}
# The lock is checked on every real run, and again in the copy. Nothing the AI passes opens it.
if [ -z "$cmd" ] && ! lock_open; then
  echo "REFUSED Tell the person: \"$WORDS_REFUSED\""
  exit 1
fi
# This program is deleted with the kit copy, as the last step. Run from a copy of itself, so it is
# not pulled out from under itself.
if [ -z "$cmd" ] && [ -z "$REMOVE_FROM_COPY" ]; then
  self=$(mktemp "${TMPDIR:-/tmp}/remove-source.XXXXXX") || { echo "REFUSED I couldn't make room to work in. Nothing was changed."; exit 1; }
  cp "$0" "$self" && REMOVE_FROM_COPY="$self" exec sh "$self"
  rm -f "$self"; echo "REFUSED I couldn't start the removal. Nothing was changed."; exit 1
fi
[ -n "$REMOVE_FROM_COPY" ] && trap 'rm -f "$REMOVE_FROM_COPY"' EXIT

DO=yes; [ "$cmd" = plan ] && DO=no
[ -d "$wfs" ] || echo "STAYS Source's own folder (~/.work-from-source) is not on this Mac"

sha() {
  if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" 2>/dev/null | cut -d' ' -f1
  else sha256sum "$1" 2>/dev/null | cut -d' ' -f1; fi
}
# 0 when the file is byte for byte this relative path's text in the installed kit, in a kept old kit,
# or its line in the project's fingerprints (the file as setup made it).
is_kit_text() { # relpath file fingerprintsfile
  for d in "$kit/project-template" "$wfs"/old/*/project-template; do
    [ -f "$d/$1" ] && cmp -s "$d/$1" "$2" && return 0
  done
  if [ -f "$3" ]; then
    want=$(awk -v p="$1" 'substr($0, 67) == p { print substr($0, 1, 64); exit }' "$3")
    [ -n "$want" ] && [ "$(sha "$2")" = "$want" ] && return 0
  fi
  return 1
}
free_name() { # dir base ext -> first of base.ext, base-2.ext ...
  n=1; c="$2$3"
  while [ -e "$1/$c" ]; do n=$((n+1)); c="$2-$n$3"; done
  printf '%s\n' "$c"
}
has_entries() { [ -s "$1" ] && grep -q '^[^#[:space:]]' "$1"; }

# ---------------------------------------------------------------- one project
nproj=0
remove_project() { # name dir
  pn="$1"; p="$2"; fpf="$wfs/fingerprints/$pn.txt"
  list=$(mktemp "${TMPDIR:-/tmp}/remove-paths.XXXXXX") || return 1   # paths to save in the commit
  gone() { # relpath
    echo "GOES $pn $1"
    [ "$DO" = yes ] || return 0
    printf '%s\n' "$1" >> "$list"; rm -f "$p/$1"
  }
  kept_as() { # from to
    echo "RENAMED $pn $1 $2"
    [ "$DO" = yes ] || return 0
    mkdir -p "$(dirname "$p/$2")" && mv "$p/$1" "$p/$2" && printf '%s\n%s\n' "$1" "$2" >> "$list"
  }
  # The rules files.
  if [ -f "$p/AGENTS.md" ]; then
    if is_kit_text AGENTS.md "$p/AGENTS.md" ""; then gone AGENTS.md
    else kept_as AGENTS.md "$(free_name "$p" rules-kept .md)"; fi
  fi
  if [ -f "$p/CLAUDE.md" ]; then
    if is_kit_text CLAUDE.md "$p/CLAUDE.md" "$fpf"; then gone CLAUDE.md
    else kept_as CLAUDE.md "$(free_name "$p" rules-kept-claude .md)"; fi
  fi
  # The person's guard list: kept as rules-kept-keep-out.txt when it has entries, else it goes with the guards.
  ko="$p/guards/keep-out.txt"; kp="$p/guards/keep-out-paused.txt"
  combined=$(mktemp "${TMPDIR:-/tmp}/remove-ko.XXXXXX")
  { [ -f "$ko" ] && cat "$ko"; [ -f "$kp" ] && cat "$kp"; } > "$combined" 2>/dev/null
  if has_entries "$combined"; then
    kname=$(free_name "$p" rules-kept-keep-out .txt)
    echo "RENAMED $pn guards/keep-out.txt $kname"
    [ "$DO" = yes ] && cp "$combined" "$p/$kname" && printf '%s\n' "$kname" >> "$list"
  fi
  for f in guards/keep-out.txt guards/keep-out-paused.txt; do
    [ -f "$p/$f" ] || continue
    [ "$DO" = yes ] && { printf '%s\n' "$f" >> "$list"; rm -f "$p/$f"; }
  done
  # The search list Source wrote for closed entries, only if it is still all Source's.
  if [ -f "$p/.ignore" ] && head -n 1 "$p/.ignore" | grep -q "^# Kept by this project's guards"; then
    if awk -v kf="$combined" 'BEGIN { while ((getline l < kf) > 0) if (l ~ /^closed /) ok["/" substr(l, 8)] = 1 }
         NR > 1 && !/^#/ && NF && !($0 in ok) { bad = 1 } END { exit bad }' "$p/.ignore"; then gone .ignore
    else echo "LEFT $pn .ignore it has lines of yours"; fi
  fi
  rm -f "$combined"
  # The rest of the kit's files: every file of the kit's template (the installed one and any kept old
  # one) that the project has, and every file its fingerprints name.
  owned=$(mktemp "${TMPDIR:-/tmp}/remove-owned.XXXXXX")
  { for t in "$kit/project-template" "$wfs"/old/*/project-template; do [ -d "$t" ] && sh "$kit/fingerprint.sh" owned "$t"; done
    [ -f "$fpf" ] && awk '{ print substr($0, 67) }' "$fpf" | grep -v '^rules:'
  } 2>/dev/null | sort -u > "$owned"
  while IFS= read -r f; do
    case "$f" in ''|AGENTS.md|CLAUDE.md|MAP.md|NOTE-FOR-NEXT-TIME.md|guards/*) continue ;; esac
    [ -f "$p/$f" ] || continue
    if is_kit_text "$f" "$p/$f" "$fpf"; then gone "$f"
    else echo "LEFT $pn $f it was changed, so it is left as it is"; fi
  done < "$owned"
  rm -f "$owned"
  # The guards folder goes whole. A file in it that is not the kit's text (a guard of the person's,
  # or a changed one) is moved to rules-kept-files, so nothing is lost and no folder is left to block.
  if [ -d "$p/guards" ]; then
    gl=$(mktemp "${TMPDIR:-/tmp}/remove-guards.XXXXXX")
    ( cd "$p" && find guards -type f ! -name .DS_Store | sort ) > "$gl"
    while IFS= read -r f; do
      case "$f" in guards/keep-out.txt|guards/keep-out-paused.txt) continue ;; esac
      if is_kit_text "$f" "$p/$f" "$fpf"; then gone "$f"
      else kept_as "$f" "rules-kept-files/$f"; fi
    done < "$gl"
    rm -f "$gl"
  fi
  # The stamps the guards wrote (not in the history), the save check on the history, empty folders.
  for h in "$p"/.git/hooks/*; do
    [ -f "$h" ] || continue
    case "$h" in *.sample) continue ;; esac
    if head -n 3 "$h" | grep -q '^# Work from Source'; then
      echo "GOES $pn .git/hooks/$(basename "$h")"; [ "$DO" = yes ] && rm -f "$h"
    fi
  done
  if [ "$DO" = yes ]; then
    rm -f "$p/.guard-last-ran" "$p/.turn-end-last-ran" "$p/.message-last-seen"
    rm -rf "$p/guards"
    for d in .claude .codex; do
      [ -d "$p/$d" ] || continue
      find "$p/$d" -name .DS_Store -type f -delete 2>/dev/null
      find "$p/$d" -depth -type d -empty -delete 2>/dev/null
    done
  fi
  # One commit: the history keeps everything.
  saved="would be saved in its history"
  if [ "$DO" = yes ]; then
    saved="not saved (no history here)"
    if [ -e "$p/.git" ] && command -v git >/dev/null 2>&1; then
      set --
      while IFS= read -r f; do
        [ -n "$f" ] || continue
        if git -C "$p" ls-files --error-unmatch -- "$f" >/dev/null 2>&1 || [ -e "$p/$f" ]; then set -- "$@" "$f"; fi
      done < "$list"
      if [ "$#" -gt 0 ] && git -C "$p" add -A -- "$@" >/dev/null 2>&1; then
        if git -C "$p" diff --cached --quiet -- "$@" 2>/dev/null; then saved="nothing to save"
        elif git -C "$p" -c user.name="Source removal" -c user.email="remove@localhost" commit -q -m "Work from Source taken out" -- "$@" >/dev/null 2>&1; then saved="saved in its history"
        else saved="NOT SAVED (the change could not be saved in its history)"; fi
      else saved="NOT SAVED (the change could not be saved in its history)"; fi
    fi
  fi
  rm -f "$list"
  echo "PROJECT $pn $saved"
}

for p in "$SOURCE"/*/; do
  p=${p%/}; [ -d "$p" ] || continue
  pn=$(basename "$p")
  [ -f "$wfs/fingerprints/$pn.txt" ] || continue
  nproj=$((nproj+1))
  remove_project "$pn" "$p"
done
[ "$nproj" = 0 ] && echo "STAYS no project under Source was set up by Source, so none is touched"
echo "STAYS every project, its files, its saved versions and its private copy on GitHub"
echo "STAYS the ChatGPT app's own hooks file, GitHub, and every setting you chose"

# ---------------------------------------------------------------- outside the projects
# The two entries in the ChatGPT app's settings file. Only their lines go (and the blank line before
# each, which Source added). The file as it was is kept in a temporary place and compared after.
cfg_drop() { # file -> stdout: the file without Source's two entries
  awk '
    function flushblanks(   i) { for (i = 1; i <= nb; i++) out[++n] = blank[i]; nb = 0 }
    { line = $0 }
    line ~ /^\[marketplaces\.work-from-source\][ \t]*$/ || line ~ /^\[plugins\."source@work-from-source"\][ \t]*$/ {
      nb = 0; if (n > 0 && out[n] ~ /^[ \t]*$/) n--
      skip = 1; next }
    skip && line ~ /^\[/ { skip = 0; flushblanks() }
    skip { if (line ~ /^[ \t]*$/) blank[++nb] = line; else nb = 0; next }
    { out[++n] = line }
    END { for (i = 1; i <= n; i++) print out[i] }' "$1"
}
if [ -f "$cfg" ] && grep -q -e '^\[marketplaces\.work-from-source\]' -e '^\[plugins\."source@work-from-source"\]' "$cfg"; then
  echo "OUT the two Source entries in $cfg"
  if [ "$DO" = yes ]; then
    keep=$(mktemp "${TMPDIR:-/tmp}/config-before.XXXXXX"); new=$(mktemp "${TMPDIR:-/tmp}/config-after.XXXXXX")
    cp -p "$cfg" "$keep" && cfg_drop "$cfg" > "$new"
    # Only lines of Source's may differ: every removed line is one of the entries' own.
    extra=$(diff "$keep" "$new" | grep '^[<>]' | grep -v -e '^< [[:space:]]*$' -e '^< \[marketplaces\.work-from-source\]' -e '^< \[plugins\."source@work-from-source"\]' \
      -e '^< source_type = ' -e '^< source = ' -e '^< enabled = true[[:space:]]*$')
    if [ -z "$extra" ] && [ -s "$keep" ]; then
      cat "$new" > "$cfg" && rm -f "$keep" "$new"
    else
      echo "LEFT settings $cfg it did not look as expected, so it is left as it is (a copy is at $keep)"; rm -f "$new"
    fi
  fi
fi
# The whole-app rules files (whole-app.sh writes them only where the person had none, when they
# chose that Source's rules reach every chat in an app): ~/.codex/AGENTS.md for the ChatGPT app and
# ~/.claude/CLAUDE.md for the Claude app. Each goes only if it is still byte for byte the kit's
# whole-app-rules.md, the installed one or a kept old one. A file that differs is the person's and
# stays. The record of the choice (whole-app.txt) goes with ~/.work-from-source.
whole_ours() { # file
  [ -f "$1" ] && [ ! -L "$1" ] || return 1
  for t in "$kit/whole-app-rules.md" "$wfs"/old/*/whole-app-rules.md; do
    [ -f "$t" ] && cmp -s "$t" "$1" && return 0
  done
  return 1
}
for wf in "$HOME/.codex/AGENTS.md" "$HOME/.claude/CLAUDE.md"; do
  [ -e "$wf" ] || [ -L "$wf" ] || continue
  if whole_ours "$wf"; then
    echo "OUT the whole-app rules file $wf"
    [ "$DO" = yes ] && rm -f "$wf"
  else
    echo "LEFT settings $wf it is not Source's text, so it is left as it is"
  fi
done
[ -d "$unlock" ] && echo "OUT the guards' unlock tickets ($unlock)"
[ -d "$wfs" ] && echo "OUT Source's own folder ($wfs)"
if [ "$DO" = yes ]; then
  rm -rf "$unlock"
  # Copies kept of the person's own files (update.sh puts them in old/PROJECT) are theirs and stay.
  # Everything else in the folder is Source's.
  for d in "$wfs"/old/*; do
    [ -e "$d" ] || continue
    case "$(basename "$d")" in kit-*|source-kit|source-kit.*|source-hook.sh|source-hook.sh.*|hooks.json|hooks.json.*) rm -rf "$d" ;; esac
  done
  if [ -n "$(ls -A "$wfs/old" 2>/dev/null)" ]; then
    for d in "$wfs"/* "$wfs"/.[!.]*; do [ "$d" = "$wfs/old" ] || rm -rf "$d"; done
    echo "LEFT copies $wfs/old the copies Source kept of the person's own files"
  else
    rm -rf "$wfs"
  fi
  echo "DONE Tell the person: \"$WORDS_DONE\""
else
  echo "PLAN nothing was changed"
fi
exit 0
