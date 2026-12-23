# Build an app

The shared build of the apps that [VpnHood! BUILDER](https://builder.vpnhood.com) makes. Each app has a repository of its own in this
organization, which holds only what makes the app its own, and calls the workflow here. So a change of how apps are built is made
once, here, and reaches every app with its next build.

An app's repository has:

- `app/`: its name and ids, its settings, its icons and its look, in place of the same files of
  [VpnHood's app template](https://github.com/vpnhood/VpnHood.App.Template).
- `.github/workflows/build.yml`: the call.

  ```yaml
  jobs:
    build:
      uses: vpnhood-builds/build-app/.github/workflows/build.yml@main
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
| `windows` | a setup (`.exe`) | none |
| `linux` | an installer with the app in it (`.run`), for 64-bit Intel and AMD | none |
| `openwrt` | a `.zip` with a package for each kind of OpenWrt router, and how to install it | none |

Every target takes `SERVER_ACCESS_KEY`, the key of the VPN that the app connects to. A keystore is a PKCS #12 file whose key is
called `app`. `ENGINE_URL`, where it is set, leads to an archive with a VpnHood that is not released yet: its packages, and
`template.patch`, what the template needs for it.

The template and VpnHood's installer are taken at the versions that `actions/prepare` and the workflow name. Raise them here, try an
app, and every app has them.
