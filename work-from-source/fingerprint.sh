#!/bin/sh
# The one program that takes and compares fingerprints (a SHA-256 of a file) for
# a project's kit-owned files. Setup, the guard starter, the project's
# session-start and check programs, and the keep-out programs all call it, so the
# logic is in one place. It runs from the kit copy: ~/.work-from-source/kit/fingerprint.sh.
# A project's fingerprints are in ~/.work-from-source/fingerprints/<project>.txt, one line
# per file: the SHA-256, two spaces, the path from the top of the project. The project's
# rules file has its own line, whose path is written rules:AGENTS.md.
# A file with no line is left alone: no fingerprint, no judgement.
# What is put back is put back from the kit copy's project-template, and each is
# written to ~/.work-from-source/repairs.log.
#   owned TEMPLATE            print the paths of the files the kit owns in a template
#   take DIR [FILE...]        write the project's whole fingerprints file, leaving out FILE...
#   retake DIR FILE...        take the fingerprint again of each FILE that has a line
#   check DIR FILE|FOLDER...  put back each file that differs from its line or is missing
#   status DIR                print each kit-owned file that differs or is missing, or the one word none if
#                             the project has no fingerprints; change nothing
#   session DIR               check every file, the ChatGPT plugin's hook file and the rules file;
#                             print one line for each thing found
# Kit-owned: every file in the project template except the project's rules (AGENTS.md),
# map and note, and the person's own guard list. The person's guard list is
# guards/keep-out.txt (with guards/keep-out-paused.txt and .ignore); it is data the
# keep-out programs write and is not in the template.
wfs="$HOME/.work-from-source"
kit="$wfs/kit"
plugin_rel="chatgpt-plugin/plugins/source/.codex-plugin/plugin.json"
kept_plugin="$wfs/kept/chatgpt-plugin-hooks.json"

sha() {
  if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" 2>/dev/null | cut -d' ' -f1
  else sha256sum "$1" 2>/dev/null | cut -d' ' -f1; fi
}
# The files the kit owns in a template folder.
owned() {
  ( cd "$1" 2>/dev/null && find . -type f | sed 's#^\./##' | sort ) | while IFS= read -r f; do
    case "$f" in
      AGENTS.md|MAP.md|NOTE-FOR-NEXT-TIME.md|guards/keep-out.txt|guards/keep-out-paused.txt|.ignore) continue ;;
    esac
    printf '%s\n' "$f"
  done
}
# The project's name: the folder under ~/Source that holds its record of versions
# (so a worktree of a project has the project's name), else the folder's own name.
pname() {
  src=$(cd "$HOME/Source" 2>/dev/null && pwd -P)
  common=$(cd "$1" 2>/dev/null && git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
  if [ -n "$src" ] && [ -n "$common" ]; then
    case "$common/" in "$src"/*) n=${common#$src/}; printf '%s\n' "${n%%/*}"; return ;; esac
  fi
  basename "$1"
}
# Replace the hash on the line for a path. Nothing is added if there is no line.
set_line() { # file path hash
  [ -f "$1" ] || return 0
  awk -v p="$2" -v h="$3" '{ if (substr($0, 67) == p) { if (!d) { print h "  " p; d = 1 } } else print }' "$1" > "$1.new.$$" \
    && mv "$1.new.$$" "$1" || rm -f "$1.new.$$"
}
line_hash() { awk -v p="$2" 'substr($0, 67) == p { print substr($0, 1, 64); exit }' "$1" 2>/dev/null; }
log() { mkdir -p "$wfs" && printf '%s  %s  %s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1" "$2" "$3" >> "$wfs/repairs.log"; }
# Put a file back from the kit copy. Writes beside it and moves, so a program that is running keeps its old text.
put_back() { # dir file
  src="$kit/project-template/$2"; dest="$1/$2"
  [ -f "$src" ] || return 1
  was_x=no; [ -x "$dest" ] && was_x=yes
  mkdir -p "$(dirname "$dest")" && cp -p "$src" "$dest.new.$$" || { rm -f "$dest.new.$$"; return 1; }
  [ "$was_x" = yes ] && chmod +x "$dest.new.$$"
  mv "$dest.new.$$" "$dest" || { rm -f "$dest.new.$$"; return 1; }
}
# Compare one file with its line. With $4 = repair, put it back. Prints changed or missing.
check_one() { # dir fpfile file repair
  want=$(line_hash "$2" "$3"); [ -n "$want" ] || return 0
  if [ -f "$1/$3" ]; then
    [ "$(sha "$1/$3")" = "$want" ] && return 0
    state=changed
  else
    state=missing
  fi
  if [ "$4" = repair ]; then
    put_back "$1" "$3" || return 0
    set_line "$2" "$3" "$(sha "$1/$3")"
    if [ "$state" = changed ]; then log "$(cd "$1" && pwd -P)" "$3" "was changed and put back from the kit copy"
    else log "$(cd "$1" && pwd -P)" "$3" "put back from the kit copy"; fi
  fi
  printf '%s %s\n' "$state" "$3"
}

cmd="$1"; dir="$2"
case "$cmd" in
  owned) owned "$2" ;;
  take)
    [ -d "$dir" ] || exit 1
    shift 2
    except=$(printf '%s\n' "$@")
    name=$(pname "$dir"); fp="$wfs/fingerprints/$name.txt"
    mkdir -p "$wfs/fingerprints" || exit 1
    {
      owned "$kit/project-template" | while IFS= read -r f; do
        [ -f "$dir/$f" ] || continue
        printf '%s\n' "$except" | grep -qxF -- "$f" && continue
        printf '%s  %s\n' "$(sha "$dir/$f")" "$f"
      done
      [ -f "$dir/AGENTS.md" ] && printf '%s  rules:AGENTS.md\n' "$(sha "$dir/AGENTS.md")"
    } > "$fp.new.$$" && mv "$fp.new.$$" "$fp" || { rm -f "$fp.new.$$"; exit 1; }
    ;;
  retake)
    shift 2
    fp="$wfs/fingerprints/$(pname "$dir").txt"
    [ -f "$fp" ] || exit 0
    for f in "$@"; do
      [ -f "$dir/$f" ] || continue
      set_line "$fp" "$f" "$(sha "$dir/$f")"
    done
    ;;
  check)
    shift 2
    fp="$wfs/fingerprints/$(pname "$dir").txt"
    [ -f "$fp" ] || exit 0
    for a in "$@"; do
      if [ -d "$dir/$a" ]; then
        ( cd "$dir" && find "$a" -type f ) | while IFS= read -r f; do check_one "$dir" "$fp" "$f" repair; done
      else
        check_one "$dir" "$fp" "$a" repair
      fi
    done
    ;;
  status)
    fp="$wfs/fingerprints/$(pname "$dir").txt"
    [ -f "$fp" ] || { echo none; exit 0; }
    awk '{ print substr($0, 67) }' "$fp" | grep -v '^rules:' | while IFS= read -r f; do check_one "$dir" "$fp" "$f" no; done
    ;;
  session)
    fp="$wfs/fingerprints/$(pname "$dir").txt"
    if [ -f "$fp" ]; then
      awk '{ print substr($0, 67) }' "$fp" | grep -v '^rules:' | while IFS= read -r f; do
        check_one "$dir" "$fp" "$f" repair
      done | while read -r state f; do
        case "$f" in guards/*) what="One of your guard files" ;; *) what="One of Source's files" ;; esac
        if [ "$state" = changed ]; then echo "FAIL $f was changed since the last session and has been put back. Tell the person: \"$what was changed since we last worked. I put it back the way it was. You don't need to do anything.\""
        else echo "FAIL $f was missing and has been put back. Tell the person: \"$what was missing since we last worked. I put it back. You don't need to do anything.\""; fi
      done
    fi
    # The ChatGPT plugin's hook file in the kit copy, against the kept copy of the shipped file.
    target="$kit/$plugin_rel"
    if [ -f "$kept_plugin" ] && ! cmp -s "$kept_plugin" "$target"; then
      if [ -f "$target" ]; then state="was changed"; else state="was missing"; fi
      if cp -p "$kept_plugin" "$target.new.$$" && mv "$target.new.$$" "$target"; then
        log plugin "$plugin_rel" "$state and put back from the kept copy"
        echo "FAIL The ChatGPT plugin's hook file ($plugin_rel in the kit copy) $state and has been put back. The ChatGPT app asks for its approval again on its Hooks page. Tell the person: \"One of your ChatGPT guard files was changed or missing since we last worked. I put it back the way it was. The app needs your OK for it again: open Settings, search for Hooks, and press Trust all.\""
      else
        rm -f "$target.new.$$"
      fi
    fi
    # The project's rules are the person's: told, never put back, and then taken again.
    if [ -f "$fp" ] && [ -f "$dir/AGENTS.md" ]; then
      want=$(line_hash "$fp" "rules:AGENTS.md")
      now=$(sha "$dir/AGENTS.md")
      if [ -n "$want" ] && [ "$want" != "$now" ]; then
        echo "The project's rules (AGENTS.md) changed since the last session. Tell the person: \"Your rules for this project changed since we last worked. I'll follow them as they are now. You don't need to do anything.\""
        set_line "$fp" "rules:AGENTS.md" "$now"
      fi
    fi
    ;;
  *) exit 0 ;;
esac
exit 0
