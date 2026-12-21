#!/bin/sh
# Prints the release code of the kit folder this program sits in, and nothing else.
# With a folder after it (sh kit-code.sh FOLDER), it prints the code of that folder instead:
# update.sh uses that to check a new kit with the copy already installed, not the new kit's own.
# The code is the first 16 hex characters of a SHA-256 over a sorted list of lines,
# one per file: the file's own SHA-256, two spaces, the path from the kit folder.
# The list is sorted with LC_ALL=C sort, so the order is the same on every Mac.
# Every file counts, including one someone added: an added file changes the code.
# Left out, and only these:
#   .DS_Store      Finder writes it when a folder is opened; it holds window positions and is never read as instructions.
#   ._*            AppleDouble files; the Mac or a zip tool writes them to carry a file's extra Mac data; no AI reads them as instructions.
#   __MACOSX       a folder some unzip tools make for those same AppleDouble files.
#   .git           a folder of version history, only there if someone put the kit in a repository.
here=$(cd "${1:-$(dirname "$0")}" && pwd -P) || exit 1
cd "$here" || exit 1
sha() { shasum -a 256 "$1" | cut -d' ' -f1; }
find . \( -name .git -o -name __MACOSX \) -prune -o ! -type d ! -name .DS_Store ! -name '._*' -print |
  sed 's|^\./||' |
  while IFS= read -r f; do
    if [ -L "$f" ] && [ ! -e "$f" ]; then h=$(printf '%s' "$(readlink "$f")" | shasum -a 256 | cut -d' ' -f1)
    else h=$(sha "$f"); fi
    printf '%s  %s\n' "$h" "$f"
  done | LC_ALL=C sort | shasum -a 256 | cut -c1-16
