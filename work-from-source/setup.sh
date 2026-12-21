#!/bin/sh
# Setup program. Plain shell only. Never overwrites a project that is there.
# Usage: sh setup.sh [project-name]   (lowercase letters, digits and dashes; thought-processor if none is given)
# It prints facts only.
KIT_DIR=$(cd "$(dirname "$0")" && pwd -P)
NAME=${1:-thought-processor}
case "$NAME" in
  ''|-*|*[!a-z0-9-]*) echo "That name can't be used: a name is lowercase letters, digits and dashes. Nothing was changed."; exit 1 ;;
esac

# On a Mac without Apple's free tool, git is only a stand-in that opens Apple's window. A project made then would
# keep no record of changes, so nothing is made until the tool is there.
if [ "$(uname -s)" = Darwin ] && [ "$(command -v git)" = /usr/bin/git ] && ! xcode-select -p >/dev/null 2>&1; then
  echo "NEEDED: Apple's free tool (Git) is not on this Mac yet. Do step 4 of START-HERE.md first, then run this again. Nothing was changed."
  exit 3
fi

SOURCE="$HOME/Source"
HOME_DIR="$HOME/.work-from-source"
KIT_COPY="$HOME_DIR/kit"

# The one place outside the projects folder: ~/.work-from-source holds the kit copy,
# the guard starter and a kept copy of it. ~/Source holds only projects.
mkdir -p "$SOURCE" "$HOME_DIR" || { echo "Could not make the Source folders. Nothing was changed."; exit 1; }

# The version functions (kit_version, version_order) are in version.sh, shared with update.sh.
. "$KIT_DIR/version.sh"

# Keep a copy of this kit, so a project can be made after the download is gone.
# It is replaced only by a newer version, never by an older one.
here_copy=$(cd "$KIT_COPY" 2>/dev/null && pwd -P)
replace=no
kit_fresh=no
if [ "$here_copy" = "$KIT_DIR" ]; then
  echo "Kit copy: this program runs from it."
elif [ ! -d "$KIT_COPY" ]; then
  replace=make
elif cmp -s "$KIT_DIR/VERSION.txt" "$KIT_COPY/VERSION.txt"; then
  echo "Kit copy: already there, same version."
else
  vnew=$(kit_version "$KIT_DIR/VERSION.txt"); vold=$(kit_version "$KIT_COPY/VERSION.txt")
  if [ -z "$vnew" ] || [ -z "$vold" ]; then
    replace=yes
  else
    case $(version_order "$vnew" "$vold") in
      newer) replace=yes ;;
      same) echo "Kit copy: already there, same version number ($vold)." ;;
      *) echo "Kit copy: the one there is version $vold, newer than this one ($vnew). It was kept." ;;
    esac
  fi
fi
if [ "$replace" != no ]; then
  kit_fresh=yes
  new="$HOME_DIR/kit-new.$$"
  rm -rf "$new"
  if mkdir "$new" && cp -R "$KIT_DIR/." "$new/"; then
    if [ -d "$KIT_COPY" ]; then
      old="$HOME_DIR/kit-old.$$"
      if mv "$KIT_COPY" "$old" && mv "$new" "$KIT_COPY"; then
        rm -rf "$old"; echo "Kit copy: replaced with this version."
      else
        [ -d "$KIT_COPY" ] || mv "$old" "$KIT_COPY" 2>/dev/null
        rm -rf "$new"; echo "Kit copy: could not be replaced. The one that was there is kept."
      fi
    else
      mv "$new" "$KIT_COPY" && echo "Kit copy: made." || { rm -rf "$new"; echo "Kit copy: could not be made."; }
    fi
  else
    rm -rf "$new"; echo "Kit copy: could not be made."
  fi
fi

# The program an app's own settings start for every session, and a kept copy of it
# that the app's settings put back if it is ever deleted. It does nothing outside
# Source, and nothing at all until an app's settings start it. It comes from the
# kit copy that is in place, so an older download never puts back an older starter.
HOOK_FROM="$KIT_COPY/source-hook.sh"
[ -f "$HOOK_FROM" ] || HOOK_FROM="$KIT_DIR/source-hook.sh"
if [ -f "$HOOK_FROM" ]; then
  mkdir -p "$HOME_DIR/kept" || echo "Guard starter: could not be put in place."
  for dest in "$HOME_DIR/hook.sh" "$HOME_DIR/kept/hook.sh"; do
    if ! cmp -s "$HOOK_FROM" "$dest"; then
      cp "$HOOK_FROM" "$dest.new.$$" && mv "$dest.new.$$" "$dest" \
        && echo "Guard starter: put in place ($dest)." || { rm -f "$dest.new.$$"; echo "Guard starter: could not be put in place ($dest)."; }
    fi
  done
fi

# A kept copy of the ChatGPT plugin's hook file. The person never changes that file, and
# the project's session-start puts it back from here if it differs. It is made when it is
# missing and when the kit copy was made or replaced just now; a changed kit copy never
# replaces it otherwise.
plug_rel="chatgpt-plugin/plugins/source/.codex-plugin/plugin.json"
if [ -f "$KIT_COPY/$plug_rel" ] && { [ ! -f "$HOME_DIR/kept/chatgpt-plugin-hooks.json" ] || [ "$kit_fresh" = yes ]; } \
   && ! cmp -s "$KIT_COPY/$plug_rel" "$HOME_DIR/kept/chatgpt-plugin-hooks.json"; then
  mkdir -p "$HOME_DIR/kept" && cp "$KIT_COPY/$plug_rel" "$HOME_DIR/kept/chatgpt-plugin-hooks.json.new.$$" \
    && mv "$HOME_DIR/kept/chatgpt-plugin-hooks.json.new.$$" "$HOME_DIR/kept/chatgpt-plugin-hooks.json" \
    && echo "Plugin hook file: kept copy put in place ($HOME_DIR/kept/chatgpt-plugin-hooks.json)." \
    || echo "Plugin hook file: kept copy could not be put in place."
fi

# An install made the old way: the kit copy was ~/Source/.source-kit and the guard starter
# ~/Source/.source-hook.sh. Both are moved, never deleted, to ~/.work-from-source/old.
# Nothing here happens if neither is there.
FP="$KIT_COPY/fingerprint.sh"
OLD_DIR="$HOME_DIR/old"
OLD_KIT_NOW=""
move_aside() { # path, name in old/. Sets MOVED_TO.
  MOVED_TO=""
  [ -e "$1" ] || [ -L "$1" ] || return 1
  mkdir -p "$OLD_DIR" || { echo "Old install: could not make $OLD_DIR. $1 was not moved."; return 1; }
  dest="$OLD_DIR/$2"; n=1
  while [ -e "$dest" ] || [ -L "$dest" ]; do n=$((n+1)); dest="$OLD_DIR/$2.$n"; done
  if mv "$1" "$dest"; then MOVED_TO="$dest"; echo "Old install: moved $1 to $dest."; return 0; fi
  echo "Old install: could not move $1."; return 1
}
old_moved=no
if move_aside "$SOURCE/.source-kit" source-kit; then OLD_KIT_NOW="$MOVED_TO"; old_moved=yes; fi
if move_aside "$SOURCE/.source-hook.sh" source-hook.sh; then old_moved=yes; fi

# The ChatGPT app's hooks file, if it is byte for byte what the old connect-chatgpt.sh wrote.
# Only then is it moved. A hooks file that differs is the person's own and is not touched
# (its old lines do nothing now: the old starter is gone). Source's plugin is registered either way.
if [ "$old_moved" = yes ] && [ -f "$HOME/.codex/hooks.json" ]; then
  ref="$KIT_COPY/old-versions/chatgpt-hooks.json"; [ -f "$ref" ] || ref="$KIT_DIR/old-versions/chatgpt-hooks.json"
  if [ -f "$ref" ] && cmp -s "$ref" "$HOME/.codex/hooks.json"; then
    move_aside "$HOME/.codex/hooks.json" hooks.json && echo "The ChatGPT app's hooks file was the one the old setup wrote. It was moved, not deleted."
  else
    echo "The ChatGPT app's hooks file at $HOME/.codex/hooks.json is not the one the old setup wrote. It was not touched; its old lines do nothing now, because the old guard starter is gone."
  fi
  sh "$KIT_COPY/connect-chatgpt.sh" 2>&1
fi

# Projects made the old way: each kit-owned file that is byte for byte the old kit's file is
# replaced with the new kit's file. One that differs was changed by the person and is left.
# AGENTS.md, MAP.md, NOTE-FOR-NEXT-TIME.md and the person's guard list are never touched.
# The project's fingerprints are then taken, leaving out every file that was left.
if [ -n "$OLD_KIT_NOW" ] && [ -d "$OLD_KIT_NOW/project-template" ] && [ -f "$FP" ]; then
  ver=$(kit_version "$KIT_COPY/VERSION.txt")
  for p in "$SOURCE"/*/; do
    p=${p%/}; [ -d "$p/guards" ] || continue
    pn=$(basename "$p"); replaced=""; left=""
    for f in $(sh "$FP" owned "$KIT_COPY/project-template" | tr ' ' '\037'); do
      f=$(printf '%s' "$f" | tr '\037' ' ')
      [ -f "$p/$f" ] || continue
      cmp -s "$p/$f" "$KIT_COPY/project-template/$f" && continue
      if [ -f "$OLD_KIT_NOW/project-template/$f" ] && cmp -s "$p/$f" "$OLD_KIT_NOW/project-template/$f"; then
        if cp -p "$KIT_COPY/project-template/$f" "$p/$f.new.$$"; then
          [ -x "$p/$f" ] && chmod +x "$p/$f.new.$$"
          if mv "$p/$f.new.$$" "$p/$f"; then
            replaced="$replaced$f
"; echo "Project $pn: $f replaced with the one from version $ver."; continue
          fi
        fi
        rm -f "$p/$f.new.$$"
      fi
      left="$left$f
"; echo "Project $pn: $f was left as it is, because it was changed."
    done
    # shellcheck disable=SC2086
    set -- $(printf '%s' "$left" | tr '\n' ' ')
    sh "$FP" take "$p" "$@" && echo "Project $pn: fingerprints taken."
    if [ -n "$replaced" ] && [ -e "$p/.git" ] && command -v git >/dev/null 2>&1; then
      set --
      while IFS= read -r f; do [ -n "$f" ] && set -- "$@" "$f"; done <<EOF_REPLACED
$replaced
EOF_REPLACED
      if git -C "$p" add -- "$@" >/dev/null 2>&1 \
         && git -C "$p" -c user.name="Source setup" -c user.email="setup@localhost" commit -q -m "Work from Source moved to version $ver" -- "$@" >/dev/null 2>&1; then
        echo "Project $pn: the replaced files are saved in its history."
      else
        echo "Project $pn: the replaced files could not be saved in its history."
      fi
    fi
  done
fi

TARGET="$SOURCE/$NAME"
echo "Setting up a project in: $TARGET"
if [ -e "$TARGET" ]; then
  # Say it is fine only if every file of the kit is there. A half-made folder is said to be half made.
  missing=$(cd "$KIT_DIR/project-template" && find . -type f | while IFS= read -r f; do [ -e "$TARGET/$f" ] || echo "$f"; done)
  if [ -z "$missing" ]; then
    echo "A folder is already there, with all its files. The project folder was not changed."
    echo "PROJECT FOLDER: $TARGET"
    exit 0
  fi
  echo "A folder is already there, but some of its files are missing. The project folder was not changed. Missing:"
  echo "$missing"
  echo "PROJECT FOLDER: $TARGET"
  exit 1
fi
mkdir -p "$TARGET" || { echo "Could not make the folder."; exit 1; }
# The first project is made while the person is still being set up. session-start.sh reads this, so nobody is told
# that the guards do not run here before the session has moved in. check.sh takes it away at the end of the test drive.
[ "$NAME" = thought-processor ] && date +%s > "$HOME_DIR/setup-under-way"
cp -R "$KIT_DIR/project-template/." "$TARGET/" || { echo "Could not copy the files."; exit 1; }
[ -f "$FP" ] && sh "$FP" take "$TARGET" && echo "Fingerprints taken: $HOME_DIR/fingerprints/$NAME.txt"
chmod +x "$TARGET/guards/before-action.sh" "$TARGET/guards/after-turn.sh" "$TARGET/guards/on-message.sh" "$TARGET/check.sh" 2>/dev/null

# Carry over how the person wants to work, from thought-processor's note.
TP_NOTE="$SOURCE/thought-processor/NOTE-FOR-NEXT-TIME.md"
if [ "$NAME" != thought-processor ] && [ -f "$TP_NOTE" ]; then
  body=$(awk '/^## How the person wants to work[[:space:]]*$/ {f=1; next} f && /^## / {exit} f {print}' "$TP_NOTE" | sed '/./,$!d')
  if [ -n "$body" ] && [ "$body" != "Nothing yet." ]; then
    note="$TARGET/NOTE-FOR-NEXT-TIME.md"
    BODY="$body" awk '/^## How the person wants to work[[:space:]]*$/ {f=1}
      f && !done && $0 == "Nothing yet." {print ENVIRON["BODY"]; done=1; next} {print}' "$note" > "$note.new" \
      && mv "$note.new" "$note" && echo "How the person wants to work: carried over from thought-processor." \
      || { rm -f "$note.new"; echo "How the person wants to work: could not be carried over."; }
  else
    echo "How the person wants to work: thought-processor's note has nothing there yet."
  fi
fi

if command -v git >/dev/null 2>&1 && git --version >/dev/null 2>&1; then
  cd "$TARGET" || exit 1
  git init -q 2>/dev/null && printf '%s\n' .guard-last-ran .turn-end-last-ran .message-last-seen >> .git/info/exclude 2>/dev/null
  # A Mac where versions were never recorded has no name and email for them, and every later save would fail.
  # Then this project gets a plain one of its own; a name and email already set on the Mac are left as they are.
  if [ -z "$(git config user.email 2>/dev/null)" ]; then
    git config user.name "Source" && git config user.email "source@localhost" \
      && echo "This Mac had no name and email for recording versions. This project uses its own: Source." \
      && echo "no name and email for versions on this Mac: the project uses its own (Source)" >> "$TARGET/SETUP-LOG.md"
  fi
  git add -A 2>/dev/null \
    && git -c user.name="Source setup" -c user.email="setup@localhost" commit -q -m "Project set up by Work from Source, pre-release version" 2>/dev/null \
    && echo "Change recording is on (git)." \
    || echo "git is present but the first record could not be made."
else
  echo "git is not available on this computer yet. Change recording is NOT on."
  echo "git missing at setup" >> "$TARGET/SETUP-LOG.md"
fi
echo "PROJECT FOLDER: $TARGET"
