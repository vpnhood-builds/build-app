#!/usr/bin/env bash
# Builds the template's Windows app and packs it into VpnHood's own setup, signed in the name of the app's owner where they gave their
# account for it. The setup is then alone in "out".
set -euo pipefail
project=app/src/VpnApp.Windows.Web
settings=(--configuration Release -p:EnableWindowsTargeting=true -p:Version="$VERSION")

sudo apt-get update -qq
sudo apt-get install -y -qq nsis p7zip-full > /dev/null

folder="$RUNNER_TEMP/windows"
dotnet publish "$project" "${settings[@]}" --runtime win-x64 --self-contained -p:VhRootLaunchersDir="$folder/launchers" --output "$folder/app"

# The app's own names, as its build knows them. Of the ones that people chose, a sign is left out that NSIS would read as its own, and
# from the app's, which names its shortcuts too, one that no file of Windows can have. An apostrophe is written as print has it, as the
# plain one ends some of the setup's texts.
property() { dotnet msbuild "$project" -nologo -p:Configuration=Release -p:EnableWindowsTargeting=true -getProperty:"$1"; }
name=$(property AssemblyName)
command=$(property VhAppCommandName)
product=$(property Product | tr -d '"$`\\/:*?<>|')
company=$(property Company | tr -d '"$`')
copyright=$(property Copyright | tr -d '"$`')
product=${product//\'/’} company=${company//\'/’} copyright=${copyright//\'/’}
options=()

# An install looks for its updates where this file says, by VpnHood's own updater. An app with no updates of its own gets neither.
updates=$(property BuilderUpdateFolderUrl)
if [ -n "$updates" ]; then
  jq --null-input --arg version "$VERSION" --arg feed "${updates}windows.json" --arg exe "$name.exe" --arg command "$command.exe" \
    '{ Version: $version, UpdateInfoUrl: $feed, UpdateCode: "1", ExeFile: $exe, CommandFile: $command }' > "$folder/publish.json"
  options+=("-DPUBLISH_INFO_FILE=$folder/publish.json" "-DUPDATER_NAME=$(property VhAppUpdaterName)")
fi

# Every program of the app has a signature, and not its setup alone: Windows may ask each of them whose it is. What is the same in every app
# has one already, so only what is this app's own is signed here. The uninstaller is inside the setup, so it is signed as that is packed.
[ -z "$SIGNING_CLIENT_SECRET" ] || bash build/scripts/take-signed-libraries.sh "$folder/app" "$(property VpnHoodVersion)"
bash build/scripts/sign-windows.sh "$folder/app" "$folder/launchers"
[ -z "$SIGNING_CLIENT_SECRET" ] || options+=("-DSIGN_SCRIPT=$PWD/build/scripts/sign-windows.ps1")

mkdir out
# the script by its whole path: it finds its other files beside it, which NSIS can't on Linux by a relative one
makensis -V2 -WX "-DPRODUCT_NAME=${product:-$name}" "-DINSTANCE_NAME=$name" "-DCOMMAND_NAME=$command" \
  "-DVERSION=$VERSION" "-DVERSION4=$VERSION.0" \
  "-DCOMPANY=${company:-$name}" "-DCOPYRIGHT=${copyright:-$name}" "-DICON=$PWD/app/app/icons/app.ico" \
  "-DSOURCE_DIR=$folder/app" "-DLAUNCHERS_DIR=$folder/launchers" "${options[@]}" \
  "-DOUTPUT_FILE=$PWD/out/$name-setup.exe" "$PWD/installer/pub/lib/vh-installer/win/install-client.nsi"
bash build/scripts/sign-windows.sh "out/$name-setup.exe"
