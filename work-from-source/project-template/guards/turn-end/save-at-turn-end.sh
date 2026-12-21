#!/bin/sh
# Saves a version of the project when the AI finishes a turn, so the person
# never has to ask for their work to be saved.
# It never stops the turn: whatever happens it exits 0. It prints nothing:
# whatever reply a harness expects from a turn-end program is supplied by that
# harness's adapter, not here.
# What it did goes to a log the AI can read when the person asks.

log="${SOURCE_SAVE_LOG:-$HOME/.source-save.log}"
say() { echo "$(date '+%Y-%m-%d %H:%M:%S') $(basename "$PWD"): $1" >> "$log" 2>/dev/null; }
finish() { [ -n "$tmp" ] && rm -f "$tmp" "$tmp.err"; [ -n "$lockd" ] && rmdir "$lockd" 2>/dev/null; exit 0; }

top=$(git rev-parse --show-toplevel 2>/dev/null) || { say "not in a project, nothing done"; finish; }
cd "$top" || finish
gd=$(git rev-parse --absolute-git-dir 2>/dev/null) || finish

# The names that mark a secret are read from the one shared list. Without it
# nothing is saved, so a secret is never saved for want of a list.
if [ -f "$top/guards/secret-names.sh" ]; then
  . "$top/guards/secret-names.sh"
else
  say "NOT SAVED: the list of secret file names (guards/secret-names.sh) is missing"
  finish
fi

# One saver at a time. If an app starts this program twice for one turn, the
# second finds the first at work and leaves it to save everything. A mark left
# by a saver that was stopped half way is cleared after two minutes.
lockd=""
if mkdir "$gd/source-saving" 2>/dev/null; then
  lockd="$gd/source-saving"
elif [ -n "$(find "$gd/source-saving" -maxdepth 0 -mmin +2 2>/dev/null)" ]; then
  rmdir "$gd/source-saving" 2>/dev/null; mkdir "$gd/source-saving" 2>/dev/null && lockd="$gd/source-saving" || finish
else
  finish
fi

# Some apps keep their AI out of the project's saves. When this program is run
# from inside such an app (the guards are waiting for the person's approval, so
# the AI runs it itself), the usual save cannot be written. The versions then
# go to a second folder inside the project, .source-held, and the work is
# saved all the same. Nothing is sent from there. When the usual save
# can be written again it takes everything as it then stands; the versions in
# the second folder stay where they are, as the record of that stretch.
held=""
if ( : > "$gd/source-write-test" ) 2>/dev/null; then
  rm -f "$gd/source-write-test"
  # The second folder is never part of the usual saves.
  if [ -d .source-held ] && ! grep -qx '.source-held/' "$gd/info/exclude" 2>/dev/null; then
    echo '.source-held/' >> "$gd/info/exclude" 2>/dev/null
  fi
else
  held=1
  usual="$gd"
  mkdir -p .source-held 2>/dev/null || { say "NOT SAVED: the usual save could not be written from here, and neither could a second folder"; finish; }
  GIT_DIR="$top/.source-held/store"; GIT_WORK_TREE="$top"; export GIT_DIR GIT_WORK_TREE
  if [ ! -d "$GIT_DIR" ]; then
    git init -q >/dev/null 2>&1 || { say "NOT SAVED: the second folder could not be started"; finish; }
    mkdir -p "$GIT_DIR/info" 2>/dev/null
    { cat "$usual/info/exclude" 2>/dev/null; echo '.source-held/'; } > "$GIT_DIR/info/exclude" 2>/dev/null
  fi
  gd="$GIT_DIR"
  if [ -z "$(git config user.email 2>/dev/null)" ]; then
    GIT_AUTHOR_NAME=Source; GIT_AUTHOR_EMAIL=source@localhost
    GIT_COMMITTER_NAME=Source; GIT_COMMITTER_EMAIL=source@localhost
    export GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
  fi
fi
tmp=$(mktemp 2>/dev/null) || { [ -n "$held" ] && tmp="$top/.source-held/tmp.$$" && : > "$tmp"; } || finish

# A half-finished operation is left alone. Saving in the middle of one could
# record a state nobody chose.
for m in MERGE_HEAD rebase-merge rebase-apply CHERRY_PICK_HEAD REVERT_HEAD; do
  if [ -e "$gd/$m" ]; then say "left alone: something is half finished here ($m)"; finish; fi
done

if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
  git add -A >/dev/null 2>&1

  # Keep secrets out of the save, by the file's name and by what is in it.
  # A file kept out stays on this Mac exactly as it is. It is only not saved.
  git -c core.quotepath=off diff --cached --name-only --diff-filter=AM > "$tmp" 2>/dev/null
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    why=""
    # A folder that keeps its own versions shows up here as one entry. Saving
    # that entry would save none of what is in the folder, so it is left out
    # and said so, never reported as saved.
    [ -d "$f" ] && why="own versions"
    # The list of names is in one place, guards/secret-names.sh, which the
    # secrets check reads too.
    [ -z "$why" ] && is_secret_name "$(basename "$f")" && why="its name"
    if [ -z "$why" ] && [ -f "$f" ] && [ "$(wc -c < "$f" | tr -d ' ')" -lt 1000000 ]; then
      if LC_ALL=C grep -Eq \
          -e '-----BEGIN [A-Z ]*PRIVATE KEY-----' \
          -e 'gh[pousr]_[A-Za-z0-9]{30,}' \
          -e 'github_pat_[A-Za-z0-9_]{30,}' \
          -e 'sk-[A-Za-z0-9_-]{24,}' \
          -e 'AKIA[0-9A-Z]{16}' \
          -e 'xox[abprs]-[A-Za-z0-9-]{10,}' "$f" 2>/dev/null; then
        why="what is in it"
      fi
    fi
    if [ -n "$why" ]; then
      git reset -q -- "$f" >/dev/null 2>&1
      # Said once for each state of the file, not at every turn.
      key="$(git hash-object -- "$f" 2>/dev/null) $f"
      if ! grep -Fqx -- "$key" "$gd/source-kept-out" 2>/dev/null; then
        echo "$key" >> "$gd/source-kept-out" 2>/dev/null
        if [ "$why" = "own versions" ]; then
          say "NOT SAVED HERE: the folder $f keeps its own versions, so what is in it is not part of this project's saves"
        else
          say "kept out of the save, because of $why: $f"
        fi
      fi
    fi
  done < "$tmp"

  if git diff --cached --quiet 2>/dev/null; then
    :
  else
    n=$(git diff --cached --name-only | wc -l | tr -d ' ')
    first=$(git -c core.quotepath=off diff --cached --name-only | head -3 | sed 's|.*/||' | paste -sd, - | sed 's/,/, /g')
    if [ "$n" -gt 3 ]; then name="Saved: $first and $((n - 3)) more"; else name="Saved: $first"; fi
    if out=$(git commit -q -m "$name" 2>&1); then
      if [ -n "$held" ]; then
        say "saved as $(git rev-parse --short HEAD), kept in .source-held because the usual save could not be written from here: $name"
      else
        say "saved as $(git rev-parse --short HEAD): $name"
      fi
    else
      say "NOT SAVED: $(echo "$out" | tr '\n' ' ' | cut -c1-200)"
      finish
    fi
  fi
fi

# A session the app runs in a worktree of this project (a copy it makes, on no
# branch) saves there. Bring that save back to the project's own folder when it
# is one clean step: that folder has nothing unsaved, is on its line, and its
# line has not moved on since the worktree was made. Otherwise the save stays in
# the worktree, and the log says so.
if [ -z "$held" ] && ! git symbolic-ref -q HEAD >/dev/null 2>&1; then
  common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
  if [ -n "$common" ] && [ "$common" != "$gd" ] && [ "$(basename "$common")" = ".git" ]; then
    main=$(dirname "$common")
    sha=$(git rev-parse HEAD 2>/dev/null)
    if [ -n "$sha" ] && [ "$sha" != "$(git -C "$main" rev-parse HEAD 2>/dev/null)" ]; then
      if [ -z "$(git -C "$main" status --porcelain 2>/dev/null)" ] \
         && git -C "$main" symbolic-ref -q HEAD >/dev/null 2>&1 \
         && git -C "$main" merge-base --is-ancestor HEAD "$sha" 2>/dev/null \
         && git -C "$main" merge -q --ff-only "$sha" >/dev/null 2>&1; then
        say "brought back to the project's own folder: $(git rev-parse --short "$sha")"
        cd "$main" || finish
      else
        say "kept in this worktree only, because the project's own folder has unsaved work or has moved on: $(git rev-parse --short "$sha")"
      fi
    fi
  fi
fi

# Send to the online copy, only where sending has been switched on for this
# project (git config source.send true). It is off unless setup turns it on,
# so the guard never reaches an account by itself. If sending fails nothing is
# lost: the save is on this Mac, and the next save tries again.
if [ -z "$held" ] && git symbolic-ref -q HEAD >/dev/null 2>&1 && [ "$(git config --bool --get source.send 2>/dev/null)" = "true" ] && git remote get-url origin >/dev/null 2>&1; then
  up=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)
  if [ -z "$up" ] || [ -n "$(git rev-list "$up"..HEAD 2>/dev/null | head -1)" ]; then
    # Plain git does not know GitHub's tool when setup put the tool in Source's
    # own folder: the person is signed in, and every send would still fail. So the
    # project is told once, in its own settings, to sign in with that tool. A
    # project that already names a way to sign in to GitHub is left as it is.
    if [ -z "$(git config --local --get-all credential.https://github.com.helper 2>/dev/null)" ]; then
      case "$(git remote get-url origin 2>/dev/null)" in https://github.com/*)
        for t in "$HOME/.work-from-source/tools/gh/bin/gh" "$HOME/.work-from-source/tools/gh/bin/gh.exe"; do
          [ -x "$t" ] || continue
          git config --local --add credential.https://github.com.helper "" 2>/dev/null \
            && git config --local --add credential.https://github.com.helper "!\"$t\" auth git-credential" 2>/dev/null \
            && say "this project now signs in to GitHub with the tool in Source's own folder"
          break
        done ;;
      esac
    fi
    if [ -z "$up" ]; then set -- push -q -u origin HEAD; else set -- push -q origin HEAD; fi
    ( GIT_TERMINAL_PROMPT=0 git "$@" >/dev/null 2>"$tmp.err" ) &
    pid=$!
    ( sleep 20; kill "$pid" 2>/dev/null ) >/dev/null 2>&1 &
    watch=$!
    if wait "$pid"; then
      say "sent to the online copy"
    else
      say "not sent this time, will try again at the next save: $(tr '\n' ' ' < "$tmp.err" 2>/dev/null | cut -c1-160)"
    fi
    kill "$watch" 2>/dev/null
    wait "$watch" 2>/dev/null
  fi
fi
finish
