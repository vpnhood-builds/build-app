#!/usr/bin/env bash
# Builds the template's Linux app as packages for OpenWrt routers, one for each kind of processor. A zip with them and a page that
# says how to install them is then alone in "out".
set -euo pipefail
project=app/src/VpnApp.Linux.Web
folder="$RUNNER_TEMP/openwrt"

for cpu in x64 arm64; do
  dotnet publish "$project" --configuration Release --runtime "linux-musl-$cpu" --self-contained -p:Version="$VERSION" --output "$folder/$cpu"
done

# The app's own names, as its build knows them once its packages are there, which give the command's. A package's name has small
# letters alone.
property() { dotnet msbuild "$project" -nologo -p:Configuration=Release -getProperty:"$1"; }
export APP_ASSEMBLY APP_COMMAND APP_NAME APP_PACKAGE
APP_ASSEMBLY=$(property AssemblyName)
APP_COMMAND=$(property VhAppCommandName)
APP_NAME=$(property Product)
APP_PACKAGE=${APP_ASSEMBLY,,}

# VpnHood's package tool knows VpnHood's own apps; until a release takes any app's names, by this patch
git -C installer apply "$PWD/build/scripts/openwrt-own-app.patch"

updates=$(property BuilderUpdateFolderUrl)
mkdir -p "$folder/files" "$folder/info" out
pack() {
  local cpu=$1 arch=$2 info=()
  # a router looks for its updates where this file says
  if [ -n "$updates" ]; then
    jq --null-input --arg version "$VERSION" --arg feed "${updates}openwrt-$arch.json" \
      '{ Version: $version, UpdateInfoUrl: $feed, UpdateCode: "1" }' > "$folder/info/$arch.json"
    info=("/info/$arch.json")
  fi
  # Alpine's apk makes OpenWrt's packages, as root, whose the files are on the router: always this one of Alpine 3.24
  docker run --rm --network none --env APP_ASSEMBLY --env APP_COMMAND --env APP_NAME --env APP_PACKAGE \
    --volume "$PWD/installer/tools/openwrt:/tools:ro" --volume "$folder/$cpu:/publish:ro" --volume "$folder/info:/info:ro" \
    --volume "$folder/files:/output" \
    alpine@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf sh /tools/build-apk.sh app "$arch" "$VERSION-r0" /publish /output "${info[@]}"
}
pack x64 x86_64
pack arm64 aarch64

APP_UPDATES='Install the new package the same way. The settings stay.'
[ -z "$updates" ] || APP_UPDATES="The router looks for a new version each night and installs it by itself. By hand: $APP_UPDATES"
page=$(<build/scripts/openwrt-readme.txt)
for key in APP_ASSEMBLY APP_COMMAND APP_NAME APP_PACKAGE APP_UPDATES; do page=${page//"@$key@"/"${!key}"}; done
printf '%s\n' "$page" > "$folder/files/README.txt"

# the packages are compressed already
(cd "$folder/files" && zip -q -0 - ./*) > "out/$APP_ASSEMBLY-openwrt.zip"
