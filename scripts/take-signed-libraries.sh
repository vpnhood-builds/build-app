#!/usr/bin/env bash
# Gives a Windows app's libraries the signatures that they have already: take-signed-libraries.sh <the app's folder> <its VpnHood's version>
# VpnHood's own come signed in its packages. Those of others (Avalonia, SQLite and more) don't, but VpnHood! CLIENT is released with the very same
# ones, signed. What is left for a build to sign is its app's own. Where the release is not there, or has another version of a library, the
# build signs that too.
set -euo pipefail
here=$(dirname "$(readlink -f "$0")")
work=$(mktemp -d)

setup="https://github.com/vpnhood/VpnHood/releases/download/v$2/VpnHoodClient-win-x64.exe"
if curl --fail --silent --show-error --location --retry 5 --output "$work/setup.exe" "$setup"; then
  7z x -y "-o$work/client" "$work/setup.exe" > "$work/7z.log" || { cat "$work/7z.log" >&2; exit 1; }
  taken=$(python3 "$here/windows-programs.py" take "$1" "$work/client")
  echo "Signed already, as in VpnHood! CLIENT $2: $(grep -c . <<< "$taken" || true) libraries"
else
  echo "::notice::VpnHood! CLIENT $2 has no Windows setup, so this build signs every library itself."
fi
rm -rf "$work"
