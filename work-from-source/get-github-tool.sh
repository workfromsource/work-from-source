#!/bin/sh
# Gets GitHub's own command-line tool (gh) onto this Mac when it is not there. Run by the AI, from the
# kit: sh get-github-tool.sh. Plain shell only. The Windows twin is get-github-tool.ps1.
#   If gh already runs here (on the PATH, in Source's own folder, or in Homebrew's usual place), it
#   prints where it is and stops. Nothing is fetched.
#   If not, it fetches GitHub's own build for this Mac from GitHub's own release (github.com/cli/cli,
#   the latest release), checks it against the checksums file published in that same release, and
#   unpacks it into ~/.work-from-source/tools/. No administrator password. Nothing is written
#   outside that folder.
# With the word look after it (sh get-github-tool.sh look) it fetches nothing: it prints where gh is, or
#   one line beginning NEEDED with the file's name and size, for the AI to put in message 49.
# On success it prints one line: the full path of gh. Use that path for every GitHub command.
# On any failure it deletes what it fetched, prints one line beginning FAIL (a plain sentence the AI
# can say as message 26's one sentence) and exits 1.
# Which build: uname -m says arm64 (Apple silicon) or x86_64 (Intel); the files are named
#   gh_VERSION_macOS_arm64.zip or gh_VERSION_macOS_amd64.zip, with gh_VERSION_checksums.txt beside them.
# For tests only: WFS_GH_RELEASES (the place the release pages are; default https://github.com/cli/cli/releases,
#   a file:// folder in a test), WFS_GH_TAG (the release's tag, such as v1.2.3; default is read from where
#   the "latest" page leads), WFS_GH_PLACES (extra folders to look for gh in; default Homebrew's two).
case "$HOME" in /*) ;; *) echo "FAIL There is no home folder to work in, so I couldn't get GitHub's tool."; exit 1 ;; esac
tools="$HOME/.work-from-source/tools"
releases=${WFS_GH_RELEASES:-https://github.com/cli/cli/releases}
places=${WFS_GH_PLACES-/opt/homebrew/bin /usr/local/bin}

fail() { echo "FAIL $1"; [ -n "$work" ] && rm -rf "$work"; exit 1; }
work=""

# 1. Already here?
for c in "$(command -v gh 2>/dev/null)" "$tools/gh/bin/gh" $(for d in $places; do echo "$d/gh"; done); do
  [ -n "$c" ] && [ -x "$c" ] && "$c" --version >/dev/null 2>&1 || continue
  case "$c" in /*) ;; *) c="$(cd "$(dirname "$c")" && pwd -P)/$(basename "$c")" ;; esac
  echo "$c"; exit 0
done

# 2. Which build.
[ "$(uname -s)" = Darwin ] || fail "I couldn't get GitHub's tool: this program is for a Mac. A PC uses get-github-tool.ps1."
case "$(uname -m)" in
  arm64) arch=arm64 ;;
  x86_64) arch=amd64 ;;
  *) fail "I couldn't get GitHub's tool: GitHub has no build for this kind of Mac." ;;
esac
command -v curl >/dev/null 2>&1 || fail "I couldn't get GitHub's tool: this Mac has no way to download it."
command -v unzip >/dev/null 2>&1 || fail "I couldn't get GitHub's tool: this Mac has no way to unpack it."
if command -v shasum >/dev/null 2>&1; then sha() { shasum -a 256 "$1" | cut -d' ' -f1; }
elif command -v sha256sum >/dev/null 2>&1; then sha() { sha256sum "$1" | cut -d' ' -f1; }
else fail "I couldn't get GitHub's tool: this Mac has no way to check it."; fi

# 3. Which release.
tag=$WFS_GH_TAG
if [ -z "$tag" ]; then
  where=$(curl -fsSL -o /dev/null -w '%{url_effective}' --max-time 60 "$releases/latest" 2>/dev/null) \
    || fail "I couldn't get GitHub's tool: I couldn't reach GitHub."
  tag=${where##*/}
fi
case "$tag" in v[0-9]*) ;; *) fail "I couldn't get GitHub's tool: GitHub's release page was not what I expected." ;; esac
ver=${tag#v}
case "$ver" in *[!0-9.]*) fail "I couldn't get GitHub's tool: GitHub's release page was not what I expected." ;; esac
zip="gh_${ver}_macOS_${arch}.zip"
sums="gh_${ver}_checksums.txt"
if [ "$1" = look ]; then
  size=$(curl -fsSIL --max-time 60 "$releases/download/$tag/$zip" 2>/dev/null | tr -d '\r' | awk 'tolower($1) == "content-length:" { n = $2 } END { if (n > 0) print n }')
  [ -n "$size" ] || fail "I couldn't get GitHub's tool: I couldn't reach GitHub."
  echo "NEEDED $zip, about $(( (size + 999999) / 1000000 )) MB"; exit 0
fi

# 4. Fetch into a working folder inside the tools folder, and nowhere else.
mkdir -p "$tools" || fail "I couldn't get GitHub's tool: I couldn't make room for it."
work=$(mktemp -d "$tools/fetch.XXXXXX") || fail "I couldn't get GitHub's tool: I couldn't make room for it."
curl -fsSL --max-time 600 -o "$work/$zip" "$releases/download/$tag/$zip" 2>/dev/null \
  || fail "I couldn't get GitHub's tool: the download from GitHub did not finish."
curl -fsSL --max-time 60 -o "$work/$sums" "$releases/download/$tag/$sums" 2>/dev/null \
  || fail "I couldn't get GitHub's tool: GitHub's check file did not download."
want=$(awk -v f="$zip" '$2 == f || $2 == "*" f { print $1; exit }' "$work/$sums")
[ -n "$want" ] || fail "I couldn't get GitHub's tool: GitHub's check file does not list it."
have=$(sha "$work/$zip")
[ "$have" = "$want" ] || fail "I couldn't get GitHub's tool: what I downloaded did not match GitHub's own check, so I threw it away."

# 5. Unpack, find gh, put it in place.
mkdir "$work/out" && unzip -q "$work/$zip" -d "$work/out" >/dev/null 2>&1 \
  || fail "I couldn't get GitHub's tool: the download would not unpack."
bin=$(find "$work/out" -type f -name gh -perm -u+x 2>/dev/null | head -n 1)
[ -n "$bin" ] || bin=$(find "$work/out" -type f -name gh 2>/dev/null | head -n 1)
[ -n "$bin" ] || fail "I couldn't get GitHub's tool: the download did not hold it."
root=$(dirname "$(dirname "$bin")")
[ "$(basename "$(dirname "$bin")")" = bin ] || fail "I couldn't get GitHub's tool: the download was not laid out as I expected."
chmod u+x "$bin" 2>/dev/null
# A Mac marks downloaded programs; ours came through curl, which does not, so nothing to clear.
"$bin" --version >/dev/null 2>&1 || fail "I couldn't get GitHub's tool: it would not run on this Mac."
rm -rf "$tools/gh"
mv "$root" "$tools/gh" || fail "I couldn't get GitHub's tool: I couldn't put it in place."
rm -rf "$work"; work=""
[ -x "$tools/gh/bin/gh" ] || fail "I couldn't get GitHub's tool: it was not in place afterwards."
echo "$tools/gh/bin/gh"
exit 0
