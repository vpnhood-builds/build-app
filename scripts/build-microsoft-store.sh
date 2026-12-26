#!/usr/bin/env bash
# Packs the template's Microsoft Store app, by the template's own script. The package is then alone in "out", without a signature, as
# Partner Center signs it.
set -euo pipefail
project=app/src/VpnApp.Windows.Microsoft

pwsh -File "$project/_publish.ps1" -version "$VERSION"
mkdir out
mv "$project"/bin/Publish/*.msix out/
