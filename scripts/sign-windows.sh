#!/usr/bin/env bash
# Signs Windows programs in the name of the app's owner, by their account at Azure Artifact Signing: sign-windows.sh <file or folder>...
# It signs what has no signature yet, as the files of others keep theirs. Without an account it does nothing.
set -euo pipefail
[ -n "${SIGNING_CLIENT_SECRET:-}" ] || exit 0
here=$(dirname "$(readlink -f "$0")")

# in a step of its own: a failure of it ends the build here, and is not taken for a list with nothing in it
unsigned=$(python3 "$here/windows-programs.py" unsigned "$@")
[ -n "$unsigned" ] || exit 0
mapfile -t files <<< "$unsigned"

jsign="$RUNNER_TEMP/jsign-7.7.jar"
if [ ! -f "$jsign" ]; then
  curl --fail --silent --show-error --location --retry 5 --output "$jsign.part" https://github.com/ebourg/jsign/releases/download/7.7/jsign-7.7.jar
  echo "61045bff112a523422fc0a8aa90b45c3606666608ad07b180809adc25dea4db1  $jsign.part" | sha256sum --check --quiet
  mv "$jsign.part" "$jsign"
fi

# The credentials go by the environment, where no list of processes shows them. A certificate there lives for three days, and the
# timestamp says that the signature is of its time.
export AZURE_TENANT_ID=$SIGNING_TENANT_ID AZURE_CLIENT_ID=$SIGNING_CLIENT_ID AZURE_CLIENT_SECRET=$SIGNING_CLIENT_SECRET
java -jar "$jsign" --storetype TRUSTEDSIGNING --keystore "$SIGNING_ENDPOINT" --alias "$SIGNING_ACCOUNT/$SIGNING_PROFILE" \
  --alg SHA-256 --tsmode RFC3161 --tsaurl http://timestamp.acs.microsoft.com/ "${files[@]}"

# its owner is told that the file is signed
unsigned=$(python3 "$here/windows-programs.py" unsigned "$@")
[ -z "$unsigned" ] || { echo "Still not signed: $unsigned" >&2; exit 1; }
