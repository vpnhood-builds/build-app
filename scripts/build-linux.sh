#!/usr/bin/env bash
# Builds the template's Linux app and packs it, with VpnHood's own installer, into one file that installs it. The file is then alone
# in "out".
set -euo pipefail
project=app/src/VpnApp.Linux.Web
version="v$VERSION"
folder="$RUNNER_TEMP/linux"

dotnet publish "$project" --configuration Release --runtime linux-x64 --self-contained -p:Version="$VERSION" --output "$folder/$version"

# the app's own names, as its build knows them; a sign that a script would read as its own is left out of the one that people chose
property() { dotnet msbuild "$project" -nologo -p:Configuration=Release -getProperty:"$1"; }
name=$(property AssemblyName)
command=$(property VhAppCommandName)
product=$(property Product | tr -d '"$`\\%')
vpn_host=$(property VhAppVpnHostName)
uninstaller=$(property VhAppUninstallerName)

# VpnHood's installer is made for VpnHood's own apps, whose releases have addresses that it names. Until a release takes any other
# app, by this patch: with no address the app is one file that its owner hands out, and with no updater it has no updates of its own.
git -C installer apply "$PWD/build/scripts/linux-own-app.patch"
updates=$(property BuilderUpdateFolderUrl)
updater=''
[ -z "$updates" ] || updater=$(property VhAppUpdaterName)

# VpnHood's scripts, with the app's names in them
info="$folder/$version/publish_info"
mkdir "$info"
declare -A values=(
  [assemblyName]=$name [productName]=${product:-$name} [launcherName]=$command [vpnHostName]=$vpn_host [uninstallerName]=$uninstaller
  [versionTag]=$version [cpu]=x64 [companyName]='' [releaseUrl]='' [packageUrl]='' [updaterName]=$updater
)
fill() {
  local text key
  text=$(<"installer/pub/lib/vh-installer/linux/$1")
  for key in "${!values[@]}"; do text=${text//"\$(${key}Param)"/"${values[$key]}"}; done
  printf '%s\n' "$text" > "$info/$2"
}
fill install-client.sh install.sh
fill uninstall.sh vhuninstall
fill kill-switch-off.sh kill-switch-off
if [ -n "$updates" ]; then
  # an install looks for its updates where this file says
  fill updater.sh vhupdate
  jq --null-input --arg version "$VERSION" --arg feed "${updates}linux.json" --arg exe "bin/$version/$name" \
    '{ Version: $version, UpdateInfoUrl: $feed, UpdateCode: "1", ExeFile: $exe }' > "$info/publish.json"
fi
if grep -rnE '\$\([a-zA-Z]+Param\)' "$info"; then
  echo "::error::A script of VpnHood asks for a value that this build doesn't give."
  exit 1
fi

# VpnHood's own launcher reads what it starts from the update feed's file, which an app with no updates has none of
cat > "$info/$command" <<LAUNCHER
#!/bin/bash
export VH_LAUNCHER_NAME="\$(basename "\$0")"
exec "\$(dirname "\$(readlink -f "\$0")")/bin/$version/$name" "\$@"
LAUNCHER

mkdir out
head=$(<build/scripts/linux-installer.sh)
head=${head//@VERSION@/"$version"}
head=${head//@LINES@/"$(wc -l <<< "$head")"}
{ printf '%s\n' "$head"; tar --owner=0 --group=0 --numeric-owner -cz -C "$folder" "$version"; } > "out/$name-linux.run"
