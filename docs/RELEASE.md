# Release Process

BetterMagic release binaries are distributed through GitHub Releases. Sparkle
appcasts are published through GitHub Pages.

## Current v0.3.0 release path

`v0.3.0` is the automatic-update bootstrap release. Users on `v0.2.x` still
need to install it manually because those builds do not include Sparkle.
Sparkle can update users from `v0.3.0` to later versions.

## Version metadata

The tag version must match `CFBundleShortVersionString`. `CFBundleVersion` uses:

```text
major * 10000 + minor * 100 + patch
```

For example, `v0.3.0` requires `CFBundleShortVersionString=0.3.0` and
`CFBundleVersion=300`.

## Local notarized packaging

Install a Developer ID Application certificate, then configure notary
credentials with either a keychain profile:

```bash
xcrun notarytool store-credentials bettermagic-notary \
  --key /path/to/AuthKey_KEYID.p8 \
  --key-id KEYID \
  --issuer ISSUER_UUID \
  --validate

export DEVELOPER_ID_APPLICATION="Developer ID Application: fangzheng luo (3Q68P2UB93)"
export NOTARY_KEYCHAIN_PROFILE="bettermagic-notary"
export NOTARIZE_RELEASE=true
./scripts/package-release.sh
```

Or pass App Store Connect API key values directly:

```bash
export DEVELOPER_ID_APPLICATION="Developer ID Application: fangzheng luo (3Q68P2UB93)"
export APP_STORE_CONNECT_API_KEY_PATH="/path/to/AuthKey_KEYID.p8"
export APP_STORE_CONNECT_KEY_ID="KEYID"
export APP_STORE_CONNECT_ISSUER_ID="ISSUER_UUID"
export NOTARIZE_RELEASE=true
./scripts/package-release.sh
```

The script writes:

```text
build/BetterMagic-v0.3.0-macos.dmg
build/BetterMagic-v0.3.0-macos.zip
build/SHA256SUMS
```

Verify generated checksums:

```bash
cd build
shasum -a 256 -c SHA256SUMS
```

## Sparkle appcast

The app is configured with:

```text
SUFeedURL=https://llfzzz.github.io/BetterMagic/appcast.xml
SUPublicEDKey=bknnPOebnBICI0ce4xMxIEhOThGEtPSDhob/Lc+G2nc=
```

Generate the appcast after packaging:

```bash
export SPARKLE_ED_PRIVATE_KEY="..."
./scripts/generate-appcast.sh v0.3.0
```

This writes `build/appcast/appcast.xml` and prepares `build/pages/` for GitHub
Pages deployment.

## GitHub Actions secrets

The tag release workflow requires these repository secrets:

```text
DEVELOPER_ID_APPLICATION_P12_BASE64
DEVELOPER_ID_APPLICATION_P12_PASSWORD
MACOS_CI_KEYCHAIN_PASSWORD
APP_STORE_CONNECT_API_KEY_P8_BASE64
APP_STORE_CONNECT_KEY_ID
APP_STORE_CONNECT_ISSUER_ID
SPARKLE_ED_PRIVATE_KEY
```

And this repository variable:

```text
DEVELOPER_ID_APPLICATION
```

Use `gh secret set` and `gh variable set` from a trusted machine. Do not commit
private keys.

## Tag release

After version metadata, changelog, tests, signing, and secrets are ready:

```bash
git tag v0.3.0
git push origin v0.3.0
```

The workflow validates the tag, runs tests, imports the Developer ID
certificate, notarizes the ZIP and DMG assets, creates the GitHub Release, and
deploys `appcast.xml` to GitHub Pages.

Before shipping, confirm:

```bash
curl -fsS https://llfzzz.github.io/BetterMagic/appcast.xml
```

If this URL redirects to `woxiangchuanaj.me`, fix GitHub Pages custom-domain
settings before publishing the Sparkle-enabled build.
