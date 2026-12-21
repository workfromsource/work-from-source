# Shared reading of a tool's input, for the checks that read a command or a path.
# It is not run by itself. guards/checks/secrets.sh and guards/checks/delete-for-good.sh
# read it, so the way a command is cut into words is in one place.
# Use:  . guards/guard-words.sh
#   guard_field NAME RAW        the value of a plain text field in the input (such as cwd)
#   guard_clean                 standard input to one line, with the fields that only describe
#                               the action (a transcript path, the folder, a description) left out
#   guard_segments              the cleaned line on standard input, cut into one line for each
#                               command (at ; & | and a line break). Quotes, brackets and commas
#                               become spaces. A word that follows < is marked with @IN@ before it.
#                               Anything written to with > is left out: that is writing, not reading.
#   guard_resolve BASE PATH     the full path a word means, from the folder BASE: ~ and $HOME
#                               are the home folder, .. is followed, and a folder that is really a
#                               link is followed to where it goes. The last name is not followed:
#                               a link is the link.
#   guard_expand BASE WORD      the same for a word with * ? or [ in it: one full path for each
#                               name it matches in BASE, or the word itself if it matches none
guard_field() {
  printf '%s' "$2" | sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\\([^\"]*\\)\".*/\\1/p"
}
guard_clean() {
  tr -d '\n' | sed 's/"transcript_path"[[:space:]]*:[[:space:]]*"[^"]*"//g; s/"cwd"[[:space:]]*:[[:space:]]*"[^"]*"//g; s/"description"[[:space:]]*:[[:space:]]*"[^"]*"//g; s/"prompt"[[:space:]]*:[[:space:]]*"[^"]*"//g'
}
guard_segments() {
  { cat; echo; } | sed -e 's/\\n/ ; /g' -e 's/\\t/ /g' -e 's/\\"/ /g' -e 's/\\\\/ /g' \
    | sed -e 's/[0-9]*>&[0-9-]*//g' -e 's/>>*[[:space:]]*[^[:space:];&|]*//g' \
    | sed -e 's/<<<*/ /g' -e 's/<(/ /g' -e 's/</ @IN@ /g' \
    | sed "s/['\"\`(){},]/ /g" \
    | tr ';&|' '\n\n\n'
}
guard_resolve() (
  base=$1; p=$2
  case "$p" in
    '~') p=$HOME ;;
    '~/'*) p="$HOME/${p#??}" ;;
    '$HOME') p=$HOME ;;
    '$HOME/'*) p="$HOME/${p#??????}" ;;
    '${HOME}') p=$HOME ;;
    '${HOME}/'*) p="$HOME/${p#????????}" ;;
  esac
  case "$p" in /*) ;; *) p="$base/$p" ;; esac
  IFS=/
  set -f
  set -- $p
  n=$#; i=0; cur=""
  for c in "$@"; do
    i=$((i+1))
    case "$c" in
      ''|.) continue ;;
      ..) cur=${cur%/*}; continue ;;
    esac
    next="$cur/$c"
    if [ "$i" -lt "$n" ] && [ -L "$next" ]; then
      real=$(cd -P "$next" 2>/dev/null && pwd -P) && next=$real
    fi
    cur=$next
  done
  printf '%s\n' "${cur:-/}"
)
guard_expand() (
  base=$1; t=$2
  case "$t" in
    '~'|'~/'*) t="$HOME${t#\~}" ;;
    '$HOME'|'$HOME/'*) t="$HOME${t#\$HOME}" ;;
    '${HOME}'|'${HOME}/'*) t="$HOME${t#\$\{HOME\}}" ;;
  esac
  case "$t" in
    *[*?[]*)
      case "$t" in /*) ;; *) t="$base/$t" ;; esac
      set +f
      for f in $t; do guard_resolve "$base" "$f"; done ;;
    *) guard_resolve "$base" "$t" ;;
  esac
)
