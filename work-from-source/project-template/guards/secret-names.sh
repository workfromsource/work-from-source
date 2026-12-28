# The one list of file names that mark a secret: a password, a key, a sign-in file.
# It is not run by itself. Two programs read it, so the list is in one place:
#   guards/turn-end/save-at-turn-end.sh  keeps a file with such a name out of the saved versions
#   guards/checks/secrets.sh             stops the AI opening, printing, copying or sending one
# Use:  . guards/secret-names.sh ; is_secret_name "some-file-name"
# Give it a file's name, not its folder. Capital letters do not matter.
# It has two parts, and both programs follow both:
#   is_key_name       names that programs give to keys and sign-in files. To add one, add it to its line.
#   is_password_name  names a person gives to a document, a sheet, a note or a picture of their
#                     passwords: "My passwords.docx", "Netflix login.txt", "recovery codes.pdf".
#                     The name has to end with such a word (a year, "list", "copy" and the like may
#                     follow), or go on with "for", "and", "to" or "at". A page about passwords
#                     ("password-policy.md", "how to choose a password.md") is an ordinary file.
# The list is the names only, and in English. A file with another name is not caught by it. What is
# inside a file is the saving guard's to check.
is_key_name() {
  # A name with none of these in it can't be on the line below. The small letters are made only where
  # there are capitals: a guard asks this of every word of a command, so it has to cost nothing.
  case "$1" in *.*|[Ii][Dd]_*|[Cc][Rr][Ee][Dd]*) ;; *) return 1 ;; esac
  k=$1; case "$k" in *[ABCDEFGHIJKLMNOPQRSTUVWXYZ]*) k=$(printf '%s' "$k" | tr 'A-Z' 'a-z') ;; esac
  case "$k" in
    .env|.env.*|*.pem|*.key|*.p12|*.pfx|*.keychain|*.keychain-db|id_rsa*|id_dsa*|id_ecdsa*|id_ed25519*|credentials|credentials.*|*.credentials|.netrc|.npmrc|.pypirc)
      return 0 ;;
  esac
  return 1
}
# Could this text have such a name in it? Most do not, and stop here at no cost.
may_name_passwords() {
  case "$1" in
    *[Pp][Aa][Ss][Ss]*|*[Pp][Ww]*|*[Pp][Ss][Ww][Dd]*|*[Ll][Oo][Gg]*[Ii][Nn]*|*[Ss][Ii][Gg][Nn]*[Ii][Nn]*|*[Cc][Rr][Ee][Dd][Ee][Nn][Tt]*|*[Cc][Oo][Dd][Ee]*|*[Kk][Ee][Yy]*|*[Pp][Hh][Rr][Aa][Ss][Ee]*|*[Pp][Ii][Nn]*|*[Cc][Oo][Mm][Bb]*|*[Ss][Ee][Ee][Dd]*|*[Ss][Ee][Cc][Rr][Ee][Tt]*|*[Aa][Nn][Ss][Ww][Ee][Rr]*|*[Ww][Ii]*[Ff][Ii]*|*[Ee][Mm][Ee][Rr][Gg][Ee][Nn][Cc][Yy]*|*[Ww][Aa][Rr][Dd][Ee][Nn]*|*[Dd][Aa][Ss][Hh][Ll][Aa][Nn][Ee]*) return 0 ;;
  esac
  return 1
}
is_password_name() {
  may_name_passwords "$1" || return 1
  # In small letters, with one space for anything that is not a letter or a digit. The kind of file
  # goes to the end after a slash: "My_Passwords-2026.docx" becomes "my passwords 2026/docx".
  printf '%s\n' "$1" | tr 'A-Z' 'a-z' | sed -E 's/(\.(bak|old|orig)|~)$//; s/\.([a-z0-9]+)$/\/\1/; s/[^a-z0-9\/]+/ /g; s/^ //; s/ ?\/ ?/\//' | {
    IFS= read -r n
    kind=""; case "$n" in */*) kind=${n##*/}; n=${n%/*} ;; esac
    case "$kind" in
      ''|txt|text|md|markdown|rtf|rtfd|doc|docx|odt|pages|xls|xlsx|xlsm|ods|numbers|csv|tsv|pdf|json|yaml|yml|png|jpg|jpeg|heic|gif|webp|zip) ;;
      *) exit 1 ;;
    esac
    case "$n" in how\ *|why\ *|what\ *|about\ *|choosing\ *|forgot\ *|forgotten\ *|reset\ *|resetting\ *|change\ *|changing\ *) exit 1 ;; esac
    many='[a-z0-9]*(passwords|passwds|passwrds|passcodes|passphrases)|pass words|pass codes|pwds|pws|pswds|logins'
    one='[a-z0-9]*(password|passwd|passwrd|passcode|passphrase)|pwd|pw|pswd'
    codes='(recovery|backup|security|login|access|pin|2fa|authenticator|door|alarm|gate|garage|safe|locker|entry|lock) codes?|(safe|locker|lock|padlock) (combination|combo)|((bank|card|atm|debit|phone|sim|door|alarm) pins?|pin (numbers?|codes?))'
    keys='(api|secret|private|access|recovery|ssh|crypto|wallet) keys?|(seed|recovery|secret|wallet) (phrase|words)|wallet seed|security answers|totp secrets?|wi ?fi (key|code|details|info)'
    signin='(login|log in|sign in|signin) (info|details|information)|login list|(my|our|all|user|username|login|admin|database|db|server|aws|google|wi ?fi) credentials'
    export='emergency kit|(lastpass|bitwarden|dashlane|1password|keepass) (vault|export|backup)( export)?'
    tail='( ([0-9]+|v[0-9]+|jan[a-z]*|feb[a-z]*|mar|march|apr|april|may|june?|july?|aug[a-z]*|sept?[a-z]*|oct[a-z]*|nov[a-z]*|dec[a-z]*|copy|list|new|old|final|latest|current|updated|backup|file|doc|document|sheet|spreadsheet|info|details|export|all|usernames?))*'
    printf '%s\n' "$n" | grep -Eq "(^| )($many|$one|$codes|$keys|$signin|$export)($tail\$| (for|and|to|at) )|^credentials$tail\$|^(my |our )?(pass|secrets?)$tail\$" && exit 0
    # "Passwords Mum.docx": one more word after the plural, unless it makes it a page about passwords.
    case "$n" in
      *' policy'|*' policies'|*' guide'|*' guidance'|*' tips'|*' rules'|*' explained'|*' reset'|*' training'|*' lesson'|*' lessons'|*' article'|*' checklist'|*' best'|*' report'|*' quiz'|*' poster'|*' slides'|*' presentation'|*' leaflet'|*' faq'|*' help'|*' research'|*' study'|*' notes'|*' security'|*' safety'|*' matter'|*' page'|*' screen') ;;
      *) printf '%s\n' "$n" | grep -Eq "(^| )($many) [a-z0-9]+$tail\$" && exit 0 ;;
    esac
    # One login on its own: "Netflix login.txt". In a .md, .json or .yaml file it is more often a page of a design.
    case "$kind" in ''|md|markdown|json|yaml|yml|png|jpg|jpeg|heic|gif|webp|zip) exit 1 ;; esac
    printf '%s\n' "$n" | grep -Eq "(^| )login( [0-9]+| copy| new| old| info| details)*\$"
  }
}
is_secret_name() { is_key_name "$1" || is_password_name "$1"; }
