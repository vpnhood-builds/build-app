#!/bin/bash
# The app's installer for Linux, with the app in it. Run it as root: sudo bash <this file>. With -help it lists its options.
{
folder=$(mktemp -d) || exit 1
trap 'rm -rf "$folder"' EXIT
if ! tail -n "+$((@LINES@ + 1))" "$0" > "$folder/package" || ! tar -xzf "$folder/package" -C "$folder" @VERSION@/publish_info; then
	echo "This file is not whole. Download it again."
	exit 1
fi
bash "$folder/@VERSION@/publish_info/install.sh" -packageFile "$folder/package" "$@"
exit
} # read whole by bash before it runs, as what follows is no script
