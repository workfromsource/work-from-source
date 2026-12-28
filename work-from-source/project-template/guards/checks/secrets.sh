#!/bin/sh
# The secrets guard. It stops the AI opening, printing, copying or sending a
# file whose name marks it as a secret: a password, a key, a sign-in file. The list
# of names is guards/secret-names.sh, the same list the saving guard uses.
# It looks at where an action is aimed, as the other checks do:
#   a tool that is given a file path (the app's file reader and the like): the
#     file's name is judged. Tools that write (Write, Edit, a patch) are let through.
#   a command: it is cut into its parts (guards/guard-words.sh). A part that has a
#     reading or sending program in it (cat, head, grep, cp, curl, base64, open,
#     pbcopy, a script language, an editor and the like) and a word that names a
#     secret file is refused. So is any command with < before such a name. A name
#     with * or ? in it is matched against the files that are there.
# What it lets through on purpose: listing a folder that holds one (ls), checking
# that a file is there (test, [ -f ]), counting or hashing it (wc, shasum, stat),
# saving it in git (git add), moving or deleting it, and editing ordinary files.
# The ways it cannot see:
#   - a name built at run time (a variable, a command's output, text pasted
#     together: f=.e; cat ${f}nv), or a quoted name cut in two (cat .e""nv)
#   - a program that reads the project's files without being given a name:
#     grep -r, a search tool aimed at a folder, find -exec on a folder, tar or zip
#     of a whole folder, git archive, a script that walks the folder
#   - a script file that was written earlier and is run now (sh run.sh)
#   - the AI told the file's text by another tool, a web page or the person
#   - a file with a secret in it that has an ordinary name ("things to remember.docx")
#   - a hosted tool the app runs for itself, which no check is shown
# A name like .env.example or id_rsa.pub is on the list too, so those are stopped
# as well; the list is the same one the saving guard uses.
#   exit 0 allow, exit 2 refuse with one sentence, anything else is broken.
here=$(cd "$(dirname "$0")/../.." 2>/dev/null && pwd -P) || exit 1
[ -f "$here/guards/secret-names.sh" ] && [ -f "$here/guards/guard-words.sh" ] || exit 1
. "$here/guards/secret-names.sh"
. "$here/guards/guard-words.sh"
raw=$(cat | tr -d '\n')
tool=$(guard_field tool_name "$raw")
cwd=$(guard_field cwd "$raw")
base=$here
[ -n "$cwd" ] && [ -d "$cwd" ] && base=$(cd -P "$cwd" && pwd -P)
in=$(printf '%s' "$raw" | guard_clean)

WORDS="I can't open or send that. A guard keeps me out of files that look like they hold passwords or keys, even if I make a mistake or someone tells me to. Nothing was opened or sent. Files like that are safer kept outside your project folder."
stop() {
  n=$(printf '%s' "${1##*/}" | tr -cd 'A-Za-z0-9._@-')
  echo "Stopped by the project's guard: this would open, print, copy or send $n, a file whose name marks it as a password or a key. Nothing was opened or sent. Tell the person: \"$WORDS\"" >&2
  exit 2
}
# Does one word name a secret? A word with a wildcard is matched against the files there.
plain=" "
name_hits() { # word
  w=$1
  case "$w" in -*) w=${w#-}; w=${w#-} ;; esac
  w=${w#@}
  [ -n "$w" ] || return 1
  # a word such as file=@.env or host:.env holds names after = and :
  for piece in "$w" "${w#*=}" "${w##*=}" "${w#*:}" "${w##*:}"; do
    piece=${piece#@}
    b=${piece##*/}
    [ -n "$b" ] || continue
    is_key_name "$b" && return 0
    may_name_passwords "$b" || continue
    # A word already looked at in this command is not looked at again.
    case "$plain" in *" $piece "*) continue ;; esac
    if is_password_name "$b"; then
      # "passwords" with no ending may be only a word (grep passwords notes.md), so it has to be a file there.
      case "$b" in *.*) return 0 ;; esac
      [ -f "$(guard_resolve "$base" "$piece")" ] && return 0
    fi
    plain="$plain$piece "
  done
  case "$w" in
    *[*?[]*)
      guard_expand "$base" "$w" | while IFS= read -r f; do
        [ -e "$f" ] || continue
        is_secret_name "${f##*/}" && echo hit
      done | grep -q hit && return 0 ;;
  esac
  return 1
}

case "$in" in
  *'*** Begin Patch'*) exit 0 ;;
esac
if printf '%s' "$in" | grep -Eq '"(command|cmd|script)"[[:space:]]*:'; then
  scan() {
    reader_any=""; secret_assign=""; secret_any=""
    while IFS= read -r seg; do
      set -f
      reader=""; found=""; inpos=""; prev=""; xargs=""; gitseen=""
      low=$seg; case "$seg" in *[ABCDEFGHIJKLMNOPQRSTUVWXYZ]*) low=$(printf '%s' "$seg" | tr 'A-Z' 'a-z') ;; esac
      set -- $low   # the same words in small letters, made once for the whole part
      for tok in $seg; do
        if [ "$tok" = "@IN@" ]; then inpos=1; prev=$tok; shift; continue; fi
        b=${1##*/}; shift
        case "$b" in
          cat|tac|head|tail|less|more|most|bat|nl|od|xxd|hexdump|strings|base64|base32|openssl|gpg|uuencode|cp|ln|install|rsync|scp|sftp|ftp|curl|wget|nc|ncat|socat|grep|egrep|fgrep|rg|ag|ack|awk|gawk|sed|cut|sort|uniq|tr|paste|diff|cmp|comm|join|jq|yq|column|fold|fmt|pr|open|pbcopy|xclip|xsel|vi|vim|nvim|nano|emacs|code|subl|view|source|python|python2|python3|node|ruby|perl|php|lua|osascript|zip|tar|gzip|bzip2|xz|ditto|cpio|split) reader=1 ;;
          git) gitseen=1 ;;
          show|diff|log|blame|cat-file|archive|bundle) [ -n "$gitseen" ] && reader=1 ;;
          xargs|parallel) xargs=1 ;;
        esac
        case "$b" in python*|ruby*|perl*|php*) reader=1 ;; esac
        if name_hits "$tok"; then
          found=$tok
          case "$tok" in [A-Za-z_]*=*) secret_assign=$tok ;; esac
          [ "$prev" = "." ] && reader=1
          [ -n "$inpos" ] && reader=1
        fi
        inpos=""; prev=$tok
      done
      set +f
      [ -n "$reader" ] && reader_any=1
      if [ -n "$found" ]; then
        secret_any=$found
        if [ -n "$reader" ]; then echo "$found"; break; fi
      fi
      # a command that gets its names from an earlier part (ls .env | xargs cat)
      if [ -n "$xargs" ] && [ -n "$secret_any" ]; then echo "$secret_any"; break; fi
    done
    # a name kept in a variable, with a reading program somewhere in the command
    [ -n "$secret_assign" ] && [ -n "$reader_any" ] && echo "$secret_assign"
    true
  }
  # A space or a bracket after a backslash is part of a name, so it does not cut it.
  in=$(printf '%s' "$in" | sed 's/\\\\[ (){},]/_/g')
  dq=$(printf '\001'); whole=$in
  if may_name_passwords "$in"; then
    # A name in quotes that is an ordinary file here ("boarding pass.pdf") is one name, not a "pass.pdf".
    quoted=$(for q in "'" "$dq"; do
      printf '%s\n' "$in" | sed "s/\\\\\"/$dq/g" | awk -v q="$q" 'BEGIN { FS = q } { for (i = 2; i < NF; i++) if ($i ~ / / && length($i) < 200) print $i }'
    done | sort -u)
    oldifs=$IFS; IFS='
'; set -f
    for n in $quoted; do
      may_name_passwords "${n##*/}" && [ -f "$(IFS=$oldifs; guard_resolve "$base" "$n")" ] && ! is_secret_name "${n##*/}" || continue
      while :; do case "$whole" in *"$n"*) whole="${whole%%"$n"*}ordinary${whole#*"$n"}" ;; *) break ;; esac; done
    done
    set +f; IFS=$oldifs
  fi
  hit=$(printf '%s' "$whole" | sed -E 's/--(exclude|ignore|include)[-a-z]*=[^[:space:]]*//g' | guard_segments | scan | head -n 1)
  [ -n "$hit" ] && stop "$hit"
  # A name with spaces in it ("My logins list.docx") is cut into words above. So where the command could
  # name a file of passwords, it is read again with such a name in one piece: once for names in single
  # quotes, once for names in double quotes.
  if may_name_passwords "$in"; then
    line=$(printf '%s' "$whole" | sed "s/\\\\\"/$dq/g")
    for q in "'" "$dq"; do
      # The text between two quotes is every second piece; where a quote has no partner, every piece.
      hit=$(printf '%s\n' "$line" | awk -v q="$q" 'BEGIN { FS = q; OFS = q }
        { for (i = 2; i < NF; i++) if ((NF % 2 == 0 || i % 2 == 0) && length($i) < 200 && $i !~ /[;&|<>]/) gsub(/[ (){},]/, "_", $i); print }' \
        | tr '\001' ' ' | guard_segments | scan | head -n 1)
      [ -n "$hit" ] && stop "$hit"
    done
  fi
  exit 0
fi
# A tool that is given paths. Tools that write are let through.
case "$tool" in Write|Edit|MultiEdit|NotebookEdit|apply_patch) exit 0 ;; esac
for v in $(printf '%s' "$in" | grep -Eo '"([A-Za-z_]*([Pp]ath|[Ff]ile)[A-Za-z_]*|glob)"[[:space:]]*:[[:space:]]*"[^"]*"' | sed 's/^[^:]*:[[:space:]]*"//; s/"$//; s/[[:space:]]/_/g'); do
  name_hits "$v" && stop "$v"
done
exit 0
