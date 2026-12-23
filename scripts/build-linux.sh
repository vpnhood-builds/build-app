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

# An app that its owner's website hands out has no update feed, so its install brings no updater. VpnHood's scripts take that once a
# release has it; until then by this patch.
git -C installer apply "$PWD/build/scripts/linux-without-updater.patch"

# VpnHood's scripts, with the app's names in them
info="$folder/$version/publish_info"
mkdir "$info"
declare -A values=(
  [assemblyName]=$name [productName]=$product [launcherName]=$command [vpnHostName]=$vpn_host [uninstallerName]=$uninstaller
  [versionTag]=$version [cpu]=x64 [companyName]='' [releaseUrl]='' [packageUrl]='' [updaterName]=''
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
if grep -rnE '\$\([a-zA-Z]+Param\)' "$info"; then
  echo "::error::A script of VpnHood asks for a value that this build doesn't give."
  exit 1
fi

# VpnHood's own launcher reads what it starts from the update feed's file, which this install has none of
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
