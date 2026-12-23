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

mkdir -p "$folder/files" out
pack() {
  local cpu=$1 arch=$2
  # Alpine's apk makes OpenWrt's packages, as root, whose the files are on the router
  docker run --rm --network none --env APP_ASSEMBLY --env APP_COMMAND --env APP_NAME --env APP_PACKAGE \
    --volume "$PWD/installer/tools/openwrt:/tools:ro" --volume "$folder/$cpu:/publish:ro" --volume "$folder/files:/output" \
    alpine:3.24 sh /tools/build-apk.sh app "$arch" "$VERSION-r0" /publish /output
}
pack x64 x86_64
pack arm64 aarch64

page=$(<build/scripts/openwrt-readme.txt)
for key in APP_ASSEMBLY APP_COMMAND APP_NAME APP_PACKAGE; do page=${page//"@$key@"/"${!key}"}; done
printf '%s\n' "$page" > "$folder/files/README.txt"

# the packages are compressed already
(cd "$folder/files" && zip -q -0 - ./*) > "out/$APP_ASSEMBLY-openwrt.zip"
