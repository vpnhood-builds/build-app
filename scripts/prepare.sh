#!/usr/bin/env bash
# Puts an app's own values ("own/app") over the template ("app").
set -euo pipefail

cp -R own/app/. app/app/
jq --arg key "$SERVER_ACCESS_KEY" '.DefaultAccessKey = ($key | select(. != "") // null)' own/app/appsettings.json > app/app/appsettings.json

if [ -n "$ENGINE_URL" ]; then
  curl --fail --silent --show-error --location --retry 5 --output engine.zip "$ENGINE_URL"
  # Windows has no unzip, but its own tar takes a zip
  if command -v unzip > /dev/null; then
    unzip -q engine.zip -d app/.packages
  else
    mkdir app/.packages
    "$SYSTEMROOT/System32/tar.exe" -xf engine.zip -C app/.packages
  fi
  rm engine.zip
  if [ -f app/.packages/template.patch ]; then git -C app apply --whitespace=nowarn .packages/template.patch; fi
fi
