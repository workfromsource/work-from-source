# The one list of file names that mark a secret: a password, a key, a sign-in file.
# It is not run by itself. Two programs read it, so the list is in one place:
#   guards/turn-end/save-at-turn-end.sh  keeps a file with such a name out of the saved versions
#   guards/checks/secrets.sh             stops the AI opening, printing, copying or sending one
# Use:  . guards/secret-names.sh ; is_secret_name "some-file-name"
# Give it a file's name, not its folder. Capital letters do not matter.
# To add a name, add it to the one line below; both programs then follow it.
# The list is the names only. What is inside a file is the saving guard's to check.
is_secret_name() {
  case "$(printf '%s' "$1" | tr 'A-Z' 'a-z')" in
    .env|.env.*|*.pem|*.key|*.p12|*.pfx|*.keychain|*.keychain-db|id_rsa*|id_dsa*|id_ecdsa*|id_ed25519*|credentials|credentials.*|*.credentials|.netrc|.npmrc|.pypirc)
      return 0 ;;
  esac
  return 1
}
