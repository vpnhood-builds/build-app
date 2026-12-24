# NSIS hands the uninstaller over to be signed before it packs it into the setup (SIGN_SCRIPT of VpnHood's install-client.nsi).
param([Parameter(Mandatory = $true)] [string]$file)
bash "$PSScriptRoot/sign-windows.sh" $file
exit $LASTEXITCODE
