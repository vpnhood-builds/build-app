#!/usr/bin/env bash
# Builds one of the template's Android apps, signed: build-android.sh <project> <aab|apk>. The file is then alone in "out".
set -euo pipefail
project=$1; format=$2

keystore="$RUNNER_TEMP/keystore.p12"
trap 'rm -f "$keystore"' EXIT
base64 --decode <<<"$KEYSTORE_BASE64" > "$keystore"

# The text by which Google knows that the app is its owner's: it looks for it in a package that the app's own key signed.
if [ -f app/app/adi-registration.properties ]; then
  mkdir -p "app/src/$project/Assets"
  cp app/app/adi-registration.properties "app/src/$project/Assets/"
fi

# the passwords are named and not given: a command line stands in the log
dotnet publish "app/src/$project" --configuration Release --output published \
  -p:Version="$VERSION" -p:AndroidKeyStore=true -p:AndroidSigningKeyStore="$keystore" -p:AndroidSigningKeyAlias=app \
  -p:AndroidSigningStorePass=env:KEYSTORE_PASSWORD -p:AndroidSigningKeyPass=env:KEYSTORE_PASSWORD

mkdir out
mv published/*-Signed."$format" out/
