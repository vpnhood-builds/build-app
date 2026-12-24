#!/usr/bin/env bash
# Builds the template's iPhone or Apple TV app, signed for the App Store: build-apple.sh <framework> <runtime>. The file is
# then alone in "out".
set -euo pipefail
framework=$1; runtime=$2

# The certificate goes into a keychain of its own, which ends with this machine. macOS reads only the older kind of PKCS #12
# file, so the file is written anew in that.
keychain="$RUNNER_TEMP/app.keychain-db"; password=$(uuidgen)
base64 --decode <<<"$CERTIFICATE_BASE64" > "$RUNNER_TEMP/given.p12"
openssl pkcs12 -in "$RUNNER_TEMP/given.p12" -passin env:CERTIFICATE_PASSWORD -nodes -out "$RUNNER_TEMP/certificate.pem"
openssl pkcs12 -export -legacy -in "$RUNNER_TEMP/certificate.pem" -passout "pass:$password" -out "$RUNNER_TEMP/certificate.p12"
security create-keychain -p "$password" "$keychain"
security set-keychain-settings -lut 21600 "$keychain"
security unlock-keychain -p "$password" "$keychain"
security import "$RUNNER_TEMP/certificate.p12" -k "$keychain" -P "$password" -T /usr/bin/codesign -T /usr/bin/security
security set-key-partition-list -S apple-tool:,apple: -s -k "$password" "$keychain" > /dev/null
security list-keychains -d user -s "$keychain" "$(security default-keychain | tr -d ' "')"
rm "$RUNNER_TEMP"/given.p12 "$RUNNER_TEMP"/certificate.*

identity=$(security find-identity -v -p codesigning "$keychain" | sed -nE 's/.*"((Apple|iPhone) Distribution:[^"]+)".*/\1/p' | head -n1)
[ -n "$identity" ] || { echo "::error::The certificate signs no app for the App Store."; exit 1; }

# the name of a profile, once it stands where the build looks for it
install_profile() {
  local file="$RUNNER_TEMP/profile" folder="$HOME/Library/MobileDevice/Provisioning Profiles"
  base64 --decode <<<"$1" > "$file"
  security cms -D -i "$file" -o "$file.plist"
  mkdir -p "$folder"
  mv "$file" "$folder/$(/usr/libexec/PlistBuddy -c 'Print :UUID' "$file.plist").mobileprovision"
  /usr/libexec/PlistBuddy -c 'Print :Name' "$file.plist"
}

# the extension's is found by its id, as the app's would not fit it
app_profile=$(install_profile "$APP_PROFILE_BASE64")
install_profile "$EXTENSION_PROFILE_BASE64" > /dev/null

# The template's list of what the app collects is of an app with accounts and purchases, and Apple compares it with what the app's
# owner answers.
cp build/scripts/apple-privacy.xcprivacy app/src/VpnApp.Ios.Apple/PrivacyInfo.xcprivacy

dotnet publish app/src/VpnApp.Ios.Apple --configuration Release --framework "$framework" --runtime "$runtime" \
  -p:Version="$VERSION" -p:ArchiveOnBuild=true -p:AutomaticProvisioning=false -p:CodesignKey="$identity" \
  -p:CodesignProvision="$app_profile"

mkdir out
find app/src/VpnApp.Ios.Apple/bin -name '*.ipa' -exec mv {} out/ \;
