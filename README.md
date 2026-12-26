# Build an app

The shared build of the apps that [VpnHood! BUILDER](https://builder.vpnhood.com) makes. Each app has a repository of its own in this
organization, which holds only what makes the app its own, and calls the workflow here. So a change of how apps are built is made
once, here.

An app's repository has:

- `app/`: its name and ids, its settings, its icons and its look, in place of the same files of
  [VpnHood's app template](https://github.com/vpnhood/VpnHood.App.Template). Beside them, for this build alone: in `app.props`
  `BuilderUpdateFolderUrl`, where the app's installs look for their updates, and `adi-registration.properties`, the text by which
  Google knows whose Android app it is. Each may be missing. An app for the Microsoft Store has in `app.props` what Partner Center gave it,
  `VhAppMsixIdentityName`, `VhAppMsixPublisher` and `VhAppMsixPublisherDisplayName`, as the template's README says.
- `.github/workflows/build.yml`: the call, of one commit: a change here reaches an app once VpnHood! BUILDER names it.

  ```yaml
  jobs:
    build:
      uses: vpnhood-builds/build-app/.github/workflows/build.yml@<commit>
      with:
        version: ${{ inputs.version }}
        targets: ${{ inputs.targets }}
      secrets: inherit
  ```

- its keys, as the repository's secrets.

Each target of `targets` is a job, and gives one file as an artifact of the target's name:

| Target | File | Secrets |
| --- | --- | --- |
| `google-play` | an app bundle (`.aab`) | `ANDROID_KEYSTORE_GOOGLE_BASE64`, `ANDROID_KEYSTORE_GOOGLE_PASSWORD` |
| `galaxy-store` | an `.apk` | `ANDROID_KEYSTORE_WEB_BASE64`, `ANDROID_KEYSTORE_WEB_PASSWORD` |
| `app-store` | an `.ipa` for the iPhone and iPad | `APPLE_DISTRIBUTION_CERT_BASE64`, `APPLE_DISTRIBUTION_CERT_PASSWORD`, `IOS_PROVISION_APP_BASE64`, `IOS_PROVISION_EXT_BASE64` |
| `apple-tv` | an `.ipa` for the Apple TV | the same certificate, `TVOS_PROVISION_APP_BASE64`, `TVOS_PROVISION_EXT_BASE64` |
| `windows` | a setup (`.exe`) | none, or `SIGNING_ENDPOINT`, `SIGNING_ACCOUNT`, `SIGNING_PROFILE`, `SIGNING_TENANT_ID`, `SIGNING_CLIENT_ID`, `SIGNING_CLIENT_SECRET` |
| `microsoft-store` | an `.msix` for Windows 11 on 64-bit Intel and AMD, unsigned: Partner Center signs it | none |
| `linux` | an installer with the app in it (`.run`), for 64-bit Intel and AMD | none |
| `openwrt` | a `.zip` with a package for each kind of OpenWrt router, and how to install it | none |

Every target takes `SERVER_ACCESS_KEY`, the key of the VPN that the app connects to. A keystore is a PKCS #12 file whose key is
called `app`. `ENGINE_URL`, where it is set, leads to an archive with a VpnHood that is not released yet: its packages, and
`template.patch` where the template needs a change for it.

With `BuilderUpdateFolderUrl` the installs of the web builds update themselves, by VpnHood's own updaters: each reads a feed in that
folder, `windows.json`, `linux.json`, `openwrt-x86_64.json` or `openwrt-aarch64.json`. The Windows app is signed by
[Jsign](https://ebourg.github.io/jsign/) with the app's owner's own account at Azure Artifact Signing: its own programs, its uninstaller and
its setup. The libraries that every app has are not signed again: VpnHood's come signed in its packages, and those of others are taken, signed,
from the release of VpnHood! CLIENT on the same VpnHood (`scripts/take-signed-libraries.sh`).

The template and VpnHood's installer are taken at the versions that `actions/prepare` and the workflow name. Raise them here, try an
app, and every app has them.
