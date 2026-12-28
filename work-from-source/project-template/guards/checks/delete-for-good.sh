#!/bin/sh
# The delete-for-good guard. It stops what cannot be undone, and only that:
#   1. deleting anything outside the project folder, or moving it to nowhere
#      (rm, rmdir, unlink, shred, trash programs, find -delete, find -exec rm,
#      mv to /dev/null, a script that deletes, a patch that deletes a file, and
#      a tool whose own name says it deletes). The project folder itself, or a
#      folder above it, counts as outside: only what is inside it is the AI's to delete.
#   2. wiping the project's saved versions: deleting or moving away .git or
#      .source-held (a .lock file in .git is let go, so a stuck save can be cleared),
#      git push --force, -f, --force-with-lease, a refspec that starts with + or :,
#      --delete, -d, --prune and --mirror, git filter-repo and bfg, a reflog
#      expiry or a prune of everything unreachable (git reflog expire --expire=now,
#      git gc --prune=now), gh repo delete, and gh api or curl with DELETE aimed at GitHub.
# Deleting inside the project is let through: the saved versions bring it back.
# Paths are worked out from the folder the action runs in: ~ and $HOME are the home
# folder, .. is followed, a wildcard is matched against the files that are there, a
# folder that is really a link is followed to where it goes, and a cd earlier in the
# same command moves the folder.
# Left out on purpose: git branch -D, git reset --hard, git stash drop, git clean and
# git filter-branch (each can be undone from the reflog or from the copy on GitHub,
# and publishing a rewritten line needs a forced push, which is stopped).
# The ways it cannot see:
#   - a path built at run time (rm -rf $DIR, rm $(cat list)), or a name cut in two by quotes
#   - a command run by a script file that was written earlier (sh clean.sh)
#   - a program that deletes without a name for it: cp /dev/null file, > file,
#     truncate, dd of=, rsync --delete, osascript telling Finder to delete
#   - xargs fed by a command that names no path (find / | xargs rm is seen only if
#     the path is written in the same command)
#   - a script language that is given its paths from a file or a variable
#   - a push through another program than git (a git library, GitHub's web page)
#   - a hosted tool the app runs for itself, which no check is shown
#   exit 0 allow, exit 2 refuse with one sentence, anything else is broken.
here=$(cd "$(dirname "$0")/../.." 2>/dev/null && pwd -P) || exit 1
[ -f "$here/guards/guard-words.sh" ] || exit 1
. "$here/guards/guard-words.sh"
proj=$here
raw=$(cat | tr -d '\n')
tool=$(guard_field tool_name "$raw")
cwd=$(guard_field cwd "$raw")
base=$proj
[ -n "$cwd" ] && [ -d "$cwd" ] && base=$(cd -P "$cwd" && pwd -P)
in=$(printf '%s' "$raw" | guard_clean)

WORDS="I can't delete that. It's outside your project, or it would remove your saved versions, and neither can be brought back. A guard stops me, and nothing was deleted. Deleting inside your project is fine, because your saved versions bring it back."
stop() { # kind text
  case "$1" in
    outside) what="this would delete or discard $2, which is outside the project folder, and that cannot be taken back." ;;
    *) what="this would wipe out or discard the project's saved versions ($2), and that cannot be taken back." ;;
  esac
  echo "Stopped by the project's guard: $what Nothing was deleted. Deleting inside the project folder is allowed. Tell the person: \"$WORDS\"" >&2
  exit 2
}
# One full path: nothing, "outside NAME" or "history NAME".
verdict() {
  a=$1
  case "$a" in
    "$proj/.git"|"$proj/.git/"*|"$proj/.source-held"|"$proj/.source-held/"*)
      case "$a" in *.lock) return 0 ;; esac
      echo "history ${a##*/}"; return 0 ;;
    "$proj"/*) return 0 ;;
  esac
  echo "outside ${a##*/}"
}
# The verdicts for some words, from the folder $1.
paths_verdict() {
  b=$1; shift
  for w in "$@"; do
    case "$w" in /dev/null) continue ;; esac
    case "$w" in *'$'*) case "$w" in '$HOME'|'$HOME/'*|'${HOME}'|'${HOME}/'*) ;; *) continue ;; esac ;; esac
    list=$(guard_expand "$b" "$w")
    oldifs=$IFS; IFS='
'
    for a in $list; do verdict "$a"; done
    IFS=$oldifs
  done
}

# A patch that deletes a file.
case "$in" in
  *'*** Begin Patch'*)
    for w in $(printf '%s' "$in" | grep -Eo '\*\*\* Delete File: [^\\"]*' | sed 's/^\*\*\* Delete File: //; s/[[:space:]]/_/g'); do
      v=$(paths_verdict "$base" "$w" | head -n 1)
      [ -n "$v" ] && { set -- $v; k=$1; shift; stop "$k" "$*"; }
    done
    exit 0 ;;
esac

if printf '%s' "$in" | grep -Eq '"(command|cmd|script)"[[:space:]]*:'; then
  scan() {
    set -f
    sbase=$base; allpaths=""; inscript=""
    while IFS= read -r seg; do
      mode=""; args=""; xargs=""
      low=$seg; case "$seg" in *[ABCDEFGHIJKLMNOPQRSTUVWXYZ]*) low=$(printf '%s' "$seg" | tr 'A-Z' 'a-z') ;; esac
      set -- $low   # the same words in small letters, made once for the whole part
      for tok in $seg; do
        case "$tok" in */*|'~'*|..*) allpaths="$allpaths $tok" ;; esac
        b=${1##*/}; shift
        if [ -z "$mode" ]; then
          case "$b" in
            rm|rmdir|unlink|shred|srm|trash|trash-put|gtrash|rip|trash-cli) mode=del ;;
            find) mode=find ;;
            mv) mode=mv ;;
            git|git.exe) mode=git ;;
            gh|gh.exe) mode=gh ;;
            curl|curl.exe) mode=curl ;;
            git-filter-repo|bfg|bfg.jar) echo "history rewriting it with $b"; break 2 ;;
            python|python2|python3|ruby|perl|php|node|lua) mode=script; inscript=1 ;;
            xargs|parallel) xargs=1 ;;
            cd|pushd) mode=cd ;;
          esac
          continue
        fi
        args="$args $tok"
      done
      set -- $args
      case "$mode" in
        cd)
          [ -n "$1" ] && [ "$1" != "-" ] && sbase=$(guard_resolve "$sbase" "$1") ;;
        del)
          opts=1; list=""
          for a in "$@"; do
            if [ -n "$opts" ]; then case "$a" in --) opts=""; continue ;; -*) continue ;; esac; fi
            list="$list $a"
          done
          [ -n "$xargs" ] && list="$list $allpaths"
          v=$(paths_verdict "$sbase" $list | head -n 1)
          [ -n "$v" ] && { echo "$v"; break; } ;;
        find)
          start=""; rest=""; seen=""; delete=""; restrict=""; execnext=""
          for a in "$@"; do
            if [ -z "$seen" ]; then case "$a" in -*|'!') seen=1 ;; *) start="$start $a"; continue ;; esac; fi
            case "$a" in
              -delete) delete=1 ;;
              -exec|-execdir|-ok|-okdir) execnext=1 ;;
              -name|-iname|-path|-ipath|-regex|-iregex|-wholename|-newer|-mtime|-mmin|-user|-size|-empty|-perm) restrict=1 ;;
              *) if [ -n "$execnext" ]; then
                   case "$(printf '%s' "${a##*/}" | tr 'A-Z' 'a-z')" in rm|rmdir|unlink|shred|srm|trash|trash-put|gtrash|rip) delete=1 ;; esac
                   execnext=""
                 fi ;;
            esac
          done
          [ -n "$delete" ] || continue
          [ -n "$start" ] || start=" ."
          for s in $start; do
            if [ "$(guard_resolve "$sbase" "$s")" = "$proj" ]; then
              if [ -z "$restrict" ]; then echo "history everything in the project folder, the saved versions with it"; break 2; fi
              continue
            fi
            v=$(paths_verdict "$sbase" "$s" | head -n 1)
            [ -n "$v" ] && { echo "$v"; break 2; }
          done ;;
        mv)
          list=""; opts=1
          for a in "$@"; do
            if [ -n "$opts" ]; then case "$a" in --) opts=""; continue ;; -*) continue ;; esac; fi
            list="$list $a"
          done
          set -- $list
          [ $# -ge 2 ] || continue
          dest=""; for a in "$@"; do dest=$a; done
          n=$#; i=0; srcs=""
          for a in "$@"; do i=$((i+1)); [ "$i" -lt "$n" ] && srcs="$srcs $a"; done
          if [ "$dest" = /dev/null ]; then
            v=$(paths_verdict "$sbase" $srcs | head -n 1)
            [ -n "$v" ] && { echo "$v"; break; }
          else
            d=$(guard_resolve "$sbase" "$dest")
            dv=$(verdict "$d")
            v=$(paths_verdict "$sbase" $srcs | head -n 1)
            case "$v" in "history "*) case "$dv" in "")  ;; *) echo "$v"; break ;; esac ;; esac
          fi ;;
        git)
          sub=""; skip=""; rest=""
          for a in "$@"; do
            if [ -n "$skip" ]; then skip=""; continue; fi
            if [ -z "$sub" ]; then
              case "$a" in -C|-c|--git-dir|--work-tree|--namespace|--exec-path) skip=1 ;; -*) ;; *) sub=$a ;; esac
              continue
            fi
            rest="$rest $a"
          done
          case "$sub" in
            push)
              for a in $rest; do
                case "$a" in
                  --force|--force-with-lease|--force-with-lease=*|--force-if-includes|--mirror|--delete|--prune) echo "history a forced or deleting push to the GitHub copy"; break 2 ;;
                  --*) ;;
                  -*[fd]*) echo "history a forced or deleting push to the GitHub copy"; break 2 ;;
                  +*|:?*) echo "history a forced or deleting push to the GitHub copy"; break 2 ;;
                esac
              done ;;
            filter-repo) echo "history rewriting it with git filter-repo"; break ;;
            reflog)
              case " $rest " in *" expire "*) case "$rest" in *now*|*all*) echo "history dropping its reflog"; break ;; esac ;; esac ;;
            gc|prune)
              case "$rest" in *--prune=now*|*--prune=all*|*--expire=now*|*--expire\ now*) echo "history pruning its unreachable versions"; break ;; esac ;;
          esac ;;
        gh)
          case " $args " in
            *" repo delete "*) echo "history deleting the GitHub copy"; break ;;
            *" api "*) case "$args" in *DELETE*|*delete*) echo "history a delete aimed at GitHub"; break ;; esac ;;
          esac ;;
        curl)
          case "$args" in *DELETE*) case "$args" in *github.com*) echo "history a delete aimed at GitHub"; break ;; esac ;; esac ;;
      esac
      if [ -n "$inscript" ] && printf '%s' "$seg" | grep -Eq 'rmtree|os\.remove|os\.unlink|os\.rmdir|unlink|rmdir|rimraf|fs\.rm|removeSync|FileUtils|rm_rf|File\.delete|shutil\.move'; then
        list=""
        for a in $seg; do case "$a" in */*|'~'*|*.git|*.source-held) list="$list $a" ;; esac; done
        v=$(paths_verdict "$sbase" $list | head -n 1)
        [ -n "$v" ] && { echo "$v"; break; }
      fi
    done
    true
  }
  hit=$(printf '%s' "$in" | guard_segments | scan | head -n 1)
  if [ -n "$hit" ]; then
    set -f; set -- $hit; k=$1; shift
    stop "$k" "$*"
  fi
  exit 0
fi

# A tool whose own name says it deletes, given paths.
case "$(printf '%s' "$tool" | tr 'A-Z' 'a-z')" in
  *delete*|*remove*|*trash*|*unlink*)
    for w in $(printf '%s' "$in" | grep -Eo '"[A-Za-z_]*([Pp]ath|[Ff]ile)[A-Za-z_]*"[[:space:]]*:[[:space:]]*"[^"]*"' | sed 's/^[^:]*:[[:space:]]*"//; s/"$//; s/[[:space:]]/_/g'); do
      v=$(paths_verdict "$base" "$w" | head -n 1)
      [ -n "$v" ] && { set -- $v; k=$1; shift; stop "$k" "$*"; }
    done ;;
esac
exit 0
