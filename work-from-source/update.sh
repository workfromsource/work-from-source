#!/bin/sh
# The update program. Run by the AI, from the kit copy: ~/.work-from-source/kit/update.sh.
# Plain shell only. It writes only inside ~/.work-from-source and to the kit-owned files and
# the unchanged rules or map of the projects under ~/Source that setup made. It never reads or
# writes the person's own hooks file, and it replaces nothing until the person has said yes
# (the AI asks first; see the update rule in the project's AGENTS.md).
#   notice                 once a week at most, if update-source.txt says where to look, fetch the
#                          latest version number; print one UPDATE line if it is higher than ours
#   check ZIP-OR-FOLDER CODE   unzip (or copy) a new kit into ~/.work-from-source/incoming and refuse
#                          unless its release code is CODE (the AI reads CODE from the page named in
#                          update-source.txt, never from the release), its version is higher than
#                          the installed one, and its ChatGPT plugin hook text is the installed one's.
#                          Prints OK <version>.
#   plan                   for the kit that passed check, print what would change, one line each:
#                            VERSION <installed> <new>
#                            KIT <project> <file>            a kit-owned file the new kit changes: replaced (the person's own
#                                                            edit of one, if any, is copied to old/ first)
#                            RULES-SAME <project> <file>     rules or map still exactly a kit's text: replaced
#                            RULES-TAILORED <project> <file> rules or map the person changed, where the
#                                                            new kit's text also changed: kept as it is
#                            WHOLE-APP-SAME <app>            the app's whole-app rules file (the person chose that Source's
#                                                            rules reach every chat) is still exactly the kit's text, and the
#                                                            new kit's text differs: replaced
#                            WHOLE-APP-TAILORED <app>        that file was changed by the person, and the new kit's text
#                                                            differs: kept as it is (not part of message 34)
#                            NEW <line>                      what is new, from CHANGES.md
#   apply                  do the plan: replace the kit copy (the old one is kept in old/), the guard
#                          starter, and every KIT and RULES-SAME file; save each project's change in its
#                          history; take its fingerprints again. RULES-TAILORED files are not touched.
#   take PROJECT FILE      swap one kept file (AGENTS.md or MAP.md) for the new kit's text. The person's
#                          own is copied to ~/.work-from-source/old/PROJECT/FILE first.
# "Still the kit's text": a project's file is the kit's when it is byte for byte the same as that
# file in the installed kit copy's project-template, or in any kit kept in ~/.work-from-source/old
# (setup writes the template's AGENTS.md and MAP.md into a project unchanged, so there is nothing
# else to fill in or compare).
case "$HOME" in /*) ;; *) echo "REFUSED There is no home folder to work in. Nothing was changed."; exit 1 ;; esac
wfs="$HOME/.work-from-source"
kit="$wfs/kit"
SOURCE="$HOME/Source"
inc="$wfs/incoming"
plugin_rel="chatgpt-plugin/plugins/source/.codex-plugin/plugin.json"
if [ -f "$kit/version.sh" ]; then . "$kit/version.sh"; else . "$(dirname "$0")/version.sh"; fi

refuse() { echo "REFUSED $1"; exit 1; }
reject() { rm -rf "$inc"; refuse "$1"; }
# The hooks part of the ChatGPT plugin's file: from its "hooks" key to the end.
hooks_part() { sed -n '/^  "hooks": {/,$p' "$1" 2>/dev/null; }
# 0 when the file is byte for byte this relative path's text in the installed kit or in a kept old kit.
is_kit_text() { # relpath file
  for d in "$kit/project-template" "$wfs"/old/*/project-template; do
    [ -f "$d/$1" ] && cmp -s "$d/$1" "$2" && return 0
  done
  return 1
}
# Write a file beside its place and move it in, so a program that is running keeps its old text.
install_file() { # from to
  was_x=no; [ -x "$2" ] && was_x=yes
  mkdir -p "$(dirname "$2")" && cp -p "$1" "$2.new.$$" || { rm -f "$2.new.$$"; return 1; }
  [ "$was_x" = yes ] && chmod +x "$2.new.$$"
  mv "$2.new.$$" "$2" || { rm -f "$2.new.$$"; return 1; }
}
# Keep the person's copy under ~/.work-from-source/old/PROJECT/. Sets BACKUP_TO.
backup() { # project relpath currentfile
  BACKUP_TO="$wfs/old/$1/$2"; n=1
  while [ -e "$BACKUP_TO" ]; do n=$((n+1)); BACKUP_TO="$wfs/old/$1/$2.$n"; done
  mkdir -p "$(dirname "$BACKUP_TO")" && cp -p "$3" "$BACKUP_TO"
}
# Save the given files of a project in its history, and nothing else the project has waiting.
commit_files() { # project dir, message, files...
  pd="$1"; msg="$2"; shift 2
  [ -e "$pd/.git" ] && command -v git >/dev/null 2>&1 || { echo "NOT-SAVED $(basename "$pd") (no history to save in)"; return 0; }
  if git -C "$pd" add -- "$@" >/dev/null 2>&1 \
     && git -C "$pd" -c user.name="Source update" -c user.email="update@localhost" commit -q -m "$msg" -- "$@" >/dev/null 2>&1; then
    echo "SAVED $(basename "$pd")"
  else
    echo "NOT-SAVED $(basename "$pd") (the change could not be saved in its history)"
  fi
}

# The whole-app rules files (whole-app.sh). One only where the person chose "on" for that app.
whole_file() { case "$1" in chatgpt) echo "$HOME/.codex/AGENTS.md" ;; claude) echo "$HOME/.claude/CLAUDE.md" ;; esac; }
# 0 when the file is byte for byte whole-app-rules.md in the installed kit or in a kept old kit.
whole_is_kit_text() {
  [ -f "$1" ] && [ ! -L "$1" ] || return 1
  for t in "$kit/whole-app-rules.md" "$wfs"/old/*/whole-app-rules.md; do
    [ -f "$t" ] && cmp -s "$t" "$1" && return 0
  done
  return 1
}
make_whole_plan() {
  [ -f "$inc/kit/whole-app-rules.md" ] || return 0
  for a in chatgpt claude; do
    [ "$(sed -n "s/^$a=//p" "$wfs/whole-app.txt" 2>/dev/null | head -n 1)" = on ] || continue
    f=$(whole_file "$a"); [ -f "$f" ] || continue
    cmp -s "$inc/kit/whole-app-rules.md" "$f" && continue
    if whole_is_kit_text "$f"; then echo "WHOLE-APP-SAME $a"; else echo "WHOLE-APP-TAILORED $a"; fi
  done
}

# ---------------------------------------------------------------- notice
cmd_notice() {
  [ -f "$kit/update-source.txt" ] || exit 0
  url=$(sed -n 's/^latest-version-url=//p' "$kit/update-source.txt" | head -n 1 | tr -d '[:space:]')
  [ -n "$url" ] || exit 0
  command -v curl >/dev/null 2>&1 || exit 0
  now=$(date +%s); last=$(cut -d' ' -f1 "$wfs/last-update-check" 2>/dev/null)
  case "$last" in ''|*[!0-9]*) last=0 ;; esac
  [ "$last" -le "$now" ] && [ $((now - last)) -lt 604800 ] && exit 0
  mkdir -p "$wfs" && printf '%s\n' "$now" > "$wfs/last-update-check" || exit 0
  tmp=$(mktemp "$wfs/latest.XXXXXX") || exit 0
  if ! curl -fsL --connect-timeout 3 --max-time 5 --max-filesize 4096 --proto '=https,file' --proto-redir '=https' -o "$tmp" "$url" </dev/null >/dev/null 2>&1; then
    rm -f "$tmp"; exit 0
  fi
  latest=$(kit_version "$tmp"); rm -f "$tmp"
  [ -n "$latest" ] || exit 0
  [ "$(version_order "$latest" "$(kit_version "$kit/VERSION.txt")")" = newer ] || exit 0
  echo "UPDATE $latest Tell the person: \"A new version of Source is ready. Before I change anything, I'll tell you what it would change. Nothing changes unless you say yes. Want to hear what's new?\" If they say yes, follow ~/.work-from-source/kit/UPDATE-STEPS.md."
}

# ---------------------------------------------------------------- check
cmd_check() {
  src="$1"; code="$2"
  [ -n "$src" ] && [ -n "$code" ] || refuse "I need the downloaded kit and the release code from Asim's page. Nothing was changed."
  [ -f "$kit/VERSION.txt" ] && [ -f "$kit/kit-code.sh" ] || refuse "Source isn't set up on this Mac yet, so there is nothing to update. Nothing was changed."
  [ -e "$src" ] || refuse "I couldn't find the download. Nothing was changed."
  rm -rf "$inc"; mkdir -p "$inc/work" || refuse "I couldn't make room to open the download. Nothing was changed."
  if [ -d "$src" ]; then
    cp -R "$src/." "$inc/work/" 2>/dev/null || reject "I couldn't copy the download. Nothing was changed."
  else
    command -v unzip >/dev/null 2>&1 || reject "This Mac can't open the download. Nothing was changed."
    unzip -q -o "$src" -d "$inc/work" >/dev/null 2>&1 || reject "I couldn't open the download. Nothing was changed."
  fi
  root=""
  if [ -f "$inc/work/VERSION.txt" ]; then root="$inc/work"
  else
    for d in "$inc/work"/*/; do [ -f "${d}VERSION.txt" ] && { root="${d%/}"; break; }; done
  fi
  [ -n "$root" ] && [ -d "$root/project-template" ] || reject "That download isn't a Work from Source kit. Nothing was changed."
  mv "$root" "$inc/kit" || reject "I couldn't open the download. Nothing was changed."
  rm -rf "$inc/work"
  # The installed copy works out the new kit's code, so a changed kit-code.sh in the download cannot say what it likes.
  got=$(sh "$kit/kit-code.sh" "$inc/kit" 2>/dev/null)
  [ -n "$got" ] && [ "$got" = "$code" ] || reject "This copy of the kit isn't the one on Asim's page, so I haven't updated anything. Nothing on your Mac has been changed."
  vnew=$(kit_version "$inc/kit/VERSION.txt"); vold=$(kit_version "$kit/VERSION.txt")
  [ -n "$vnew" ] || reject "I couldn't find the version number of that kit. Nothing was changed."
  if [ -n "$vold" ] && [ "$(version_order "$vnew" "$vold")" != newer ]; then
    reject "That kit is version $vnew, and you already have version $vold, so there is nothing newer in it. Nothing was changed."
  fi
  if [ "$(hooks_part "$inc/kit/$plugin_rel")" != "$(hooks_part "$kit/$plugin_rel")" ]; then
    reject "That kit would change the ChatGPT guards' hook text, which an update never does, so I haven't updated anything. Nothing was changed."
  fi
  printf '%s %s\n' "$vnew" "$got" > "$inc/checked"
  echo "OK $vnew"
}

# What a checked kit is, read again before anything uses it. Sets vnew and vold.
need_checked() {
  [ -f "$inc/checked" ] && [ -d "$inc/kit" ] || refuse "No new kit has been checked yet. Nothing was changed."
  read -r vnew ccode < "$inc/checked"
  [ "$(sh "$kit/kit-code.sh" "$inc/kit" 2>/dev/null)" = "$ccode" ] || { rm -rf "$inc"; refuse "The checked kit has changed since it was checked. Nothing was changed."; }
  vold=$(kit_version "$kit/VERSION.txt")
  [ -z "$vold" ] || [ "$(version_order "$vnew" "$vold")" = newer ] || refuse "That kit is not newer than the one you have. Nothing was changed."
}

# ---------------------------------------------------------------- plan
# One line per file that would change: MARK project file.
make_plan() {
  new="$inc/kit/project-template"
  files=$(cd "$new" && find . -type f | sed 's#^\./##' | sort)
  for p in "$SOURCE"/*/; do
    p="${p%/}"; [ -d "$p" ] || continue
    pn=$(basename "$p"); [ -f "$wfs/fingerprints/$pn.txt" ] || continue
    printf '%s\n' "$files" | while IFS= read -r f; do
      [ -n "$f" ] || continue
      case "$f" in
        NOTE-FOR-NEXT-TIME.md|guards/keep-out.txt|guards/keep-out-paused.txt|.ignore|.DS_Store|*/.DS_Store|._*|*/._*) continue ;;
      esac
      cur="$p/$f"
      [ -f "$cur" ] && cmp -s "$new/$f" "$cur" && continue
      case "$f" in
        AGENTS.md|MAP.md)
          if [ ! -f "$cur" ] || is_kit_text "$f" "$cur"; then echo "RULES-SAME $pn $f"
          elif [ -f "$kit/project-template/$f" ] && cmp -s "$new/$f" "$kit/project-template/$f"; then :
          else echo "RULES-TAILORED $pn $f"; fi ;;
        *)
          # A kit file the person changed, which the new kit does not change, is left as it is.
          if [ -f "$cur" ] && ! is_kit_text "$f" "$cur" && [ -f "$kit/project-template/$f" ] && cmp -s "$new/$f" "$kit/project-template/$f"; then :
          else echo "KIT $pn $f"; fi ;;
      esac
    done
  done
}
# The lines of CHANGES.md for versions newer than the installed one, up to the new one.
make_news() {
  [ -f "$inc/kit/CHANGES.md" ] || return 0
  inc_on=no
  while IFS= read -r line; do
    case "$line" in
      "## "*) v=${line#\#\# }; v=$(printf '%s' "$v" | tr -d '[:space:]')
        if [ "$(version_order "$v" "$vold")" = newer ] && [ "$(version_order "$v" "$vnew")" != newer ]; then inc_on=yes; else inc_on=no; fi ;;
      "- "*) [ "$inc_on" = yes ] && echo "NEW ${line#- }" ;;
    esac
  done < "$inc/kit/CHANGES.md"
}
cmd_plan() {
  need_checked
  echo "VERSION $vold $vnew"
  p=$(make_plan)
  w=$(make_whole_plan)
  [ -n "$p" ] && printf '%s\n' "$p"
  [ -n "$w" ] && printf '%s\n' "$w"
  make_news
  [ -n "$p$w" ] || echo "No file in any project would change."
}

# ---------------------------------------------------------------- apply
cmd_apply() {
  need_checked
  plan=$(make_plan)
  wplan=$(make_whole_plan)   # worked out before the kit copy is replaced, while the old text is still the installed one
  # 1. The kit copy. The old one is kept in old/, so what a project was made from can still be compared.
  mkdir -p "$wfs/old" || refuse "I couldn't make room to keep the old kit. Nothing was changed."
  odest="$wfs/old/kit-$vold"; n=1
  while [ -e "$odest" ]; do n=$((n+1)); odest="$wfs/old/kit-$vold.$n"; done
  stage="$wfs/kit-new.$$"; rm -rf "$stage"
  mkdir "$stage" && cp -R "$inc/kit/." "$stage/" || { rm -rf "$stage"; refuse "I couldn't copy the new kit. Nothing was changed."; }
  if ! mv "$kit" "$odest"; then rm -rf "$stage"; refuse "I couldn't put the new kit in place. Nothing was changed."; fi
  if ! mv "$stage" "$kit"; then mv "$odest" "$kit"; rm -rf "$stage"; refuse "I couldn't put the new kit in place. Nothing was changed."; fi
  echo "KIT-COPY version $vnew (the old one is kept in $odest)"
  # 2. The guard starter and the kept copies.
  mkdir -p "$wfs/kept"
  for dest in "$wfs/hook.sh" "$wfs/kept/hook.sh"; do
    cmp -s "$kit/source-hook.sh" "$dest" || install_file "$kit/source-hook.sh" "$dest" || echo "NOT-DONE guard starter ($dest)"
  done
  cmp -s "$kit/$plugin_rel" "$wfs/kept/chatgpt-plugin-hooks.json" || install_file "$kit/$plugin_rel" "$wfs/kept/chatgpt-plugin-hooks.json"
  # 3. Each project.
  for pn in $(printf '%s\n' "$plan" | awk '$1=="KIT"||$1=="RULES-SAME"{print $2}' | sort -u); do
    p="$SOURCE/$pn"; list="$wfs/files.$$"; : > "$list"
    printf '%s\n' "$plan" | awk -v p="$pn" '($1=="KIT"||$1=="RULES-SAME") && $2==p {print $1 " " $3}' | while read -r mark f; do
      src="$kit/project-template/$f"; dest="$p/$f"
      if [ "$mark" = KIT ] && [ -f "$dest" ] && ! is_kit_text "$f" "$dest"; then
        backup "$pn" "$f" "$dest" && echo "KEPT-COPY $pn $f (the one that was there is kept at $BACKUP_TO)"
      fi
      if install_file "$src" "$dest"; then echo "$f" >> "$list"; echo "UPDATED $pn $f"; else echo "NOT-DONE $pn $f"; fi
    done
    sh "$kit/fingerprint.sh" take "$p" </dev/null >/dev/null 2>&1 && echo "FINGERPRINTS $pn"
    set --
    while IFS= read -r f; do [ -n "$f" ] && set -- "$@" "$f"; done < "$list"
    rm -f "$list"
    [ "$#" -gt 0 ] && commit_files "$p" "Work from Source updated to version $vnew" "$@"
  done
  printf '%s\n' "$plan" | awk '$1=="RULES-TAILORED"{print "LEFT-AS-IT-IS " $2 " " $3}'
  # 4. The whole-app rules files: replaced only where still exactly the old kit's text and the choice is on.
  for a in $(printf '%s\n' "$wplan" | awk '$1=="WHOLE-APP-SAME"{print $2}'); do
    if [ -f "$kit/whole-app-rules.md" ] && install_file "$kit/whole-app-rules.md" "$(whole_file "$a")"; then echo "UPDATED whole-app $a"; else echo "NOT-DONE whole-app $a"; fi
  done
  printf '%s\n' "$wplan" | awk '$1=="WHOLE-APP-TAILORED"{print "LEFT-AS-IT-IS whole-app " $2}'
  rm -rf "$inc"
  echo "DONE $vnew"
}

# ---------------------------------------------------------------- take
cmd_take() {
  pn="$1"; f="$2"
  case "$pn" in ''|-*|*[!a-z0-9-]*) refuse "I need the name of a project. Nothing was changed." ;; esac
  case "$f" in AGENTS.md|MAP.md) ;; *) refuse "Only a project's rules or map can be swapped for the new version. Nothing was changed." ;; esac
  p="$SOURCE/$pn"
  [ -d "$p" ] && [ -f "$wfs/fingerprints/$pn.txt" ] || refuse "That isn't a Source project. Nothing was changed."
  [ -f "$kit/project-template/$f" ] || refuse "The kit has no such file. Nothing was changed."
  if [ -f "$p/$f" ]; then
    cmp -s "$kit/project-template/$f" "$p/$f" && { echo "ALREADY $pn $f"; exit 0; }
    backup "$pn" "$f" "$p/$f" || refuse "I couldn't keep a copy of yours, so I changed nothing."
  fi
  install_file "$kit/project-template/$f" "$p/$f" || refuse "I couldn't replace the file. Nothing was changed."
  sh "$kit/fingerprint.sh" take "$p" </dev/null >/dev/null 2>&1
  v=$(kit_version "$kit/VERSION.txt")
  commit_files "$p" "Work from Source updated to version $v: $f replaced with the new version" "$f"
  echo "TAKEN $pn $f (the one that was there is kept at ${BACKUP_TO:-nowhere, there was none})"
}

cmd="$1"
case "$cmd" in
  notice) cmd_notice ;;
  check) cmd_check "$2" "$3" ;;
  plan) cmd_plan ;;
  apply) cmd_apply ;;
  take) cmd_take "$2" "$3" ;;
  *) echo "Usage: sh update.sh notice | check ZIP-OR-FOLDER CODE | plan | apply | take PROJECT FILE"; exit 1 ;;
esac
exit 0
