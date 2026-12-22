#!/usr/bin/env bash
# Builds the template's Windows app and packs it into VpnHood's own setup. The setup is then alone in "out".
set -euo pipefail
project=app/src/VpnApp.Windows.Web
settings=(--configuration Release -p:EnableWindowsTargeting=true -p:Version="$VERSION")

sudo apt-get update -qq
sudo apt-get install -y -qq nsis > /dev/null

folder="$RUNNER_TEMP/windows"
dotnet publish "$project" "${settings[@]}" --runtime win-x64 --self-contained -p:VhRootLaunchersDir="$folder/launchers" --output "$folder/app"

# the app's own names, as its build knows them
property() { dotnet msbuild "$project" -nologo -p:Configuration=Release -p:EnableWindowsTargeting=true -getProperty:"$1"; }
name=$(property AssemblyName)

# An app handed out by its owner's website names no update feed: it hears of a new version there alone.
jq --null-input --arg version "$VERSION" '{ Version: $version }' > "$folder/publish.json"

mkdir out
# the script by its whole path: it finds its other files beside it, which NSIS can't on Linux by a relative one
makensis -V2 -WX "-DPRODUCT_NAME=$(property Product)" "-DINSTANCE_NAME=$name" "-DCOMMAND_NAME=$(property VhAppCommandName)" \
  "-DUPDATER_NAME=$(property VhAppUpdaterName)" "-DVERSION=$VERSION" "-DVERSION4=$VERSION.0" \
  "-DCOMPANY=$(property Company)" "-DCOPYRIGHT=$(property Copyright)" "-DICON=$PWD/app/app/icons/app.ico" \
  "-DSOURCE_DIR=$folder/app" "-DLAUNCHERS_DIR=$folder/launchers" "-DPUBLISH_INFO_FILE=$folder/publish.json" \
  "-DOUTPUT_FILE=$PWD/out/$name-setup.exe" "$PWD/installer/pub/lib/vh-installer/win/install-client.nsi"
