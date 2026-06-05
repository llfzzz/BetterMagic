# Release Process

BetterMaigc release binaries are distributed through GitHub Releases. Automatic
Sparkle updates and tag-triggered notarized releases are deferred until Apple
Developer Program enrollment is approved.

## Current v0.2.0 release path

Use this path while Developer ID signing and notarization are unavailable.

```bash
./scripts/package-release.sh
```

The script builds the release app, writes a zip archive under `build/`, and
generates a drag-to-Applications DMG plus `build/SHA256SUMS`.

Verify generated checksums:

```bash
cd build
shasum -a 256 -c SHA256SUMS
```

Upload these files manually to the GitHub release:

```text
build/BetterMaigc-v0.2.0-macos.dmg
build/BetterMaigc-v0.2.0-macos.zip
build/SHA256SUMS
```

Users may see Gatekeeper warnings for ad-hoc signed builds. This is expected
until the Developer ID certificate is available.

## Version metadata

The tag version must match `CFBundleShortVersionString`. `CFBundleVersion` uses:

```text
major * 10000 + minor * 100 + patch
```

For example, `v0.2.0` requires `CFBundleShortVersionString=0.2.0` and
`CFBundleVersion=200`.

## After Apple Developer approval

When Developer ID access is available, create a Developer ID Application
certificate, configure notarization credentials, then use:

```bash
export DEVELOPER_ID_APPLICATION="Developer ID Application: Example (TEAMID)"
export NOTARY_KEYCHAIN_PROFILE="bettermaigc-notary"
./scripts/notarize-app.sh
```

After notarized manual releases work, re-enable the deferred automation plan:

- Add Sparkle 2.
- Add `SUFeedURL` and `SUPublicEDKey`.
- Add the GitHub Actions tag release workflow.
- Add the Developer ID, App Store Connect API, and Sparkle secrets.
- Publish `appcast.xml` through GitHub Pages.
