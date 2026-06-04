# Release Process

BetterMaigc release binaries are distributed through GitHub Releases. Build
outputs stay out of the source tree because the repository should remain focused
on source code, documentation, tests, and reproducible build scripts.

## Local package

```bash
./scripts/package-release.sh
```

The script builds the release app, writes a zip archive under `build/`, and
generates a drag-to-Applications DMG plus `build/SHA256SUMS`.

Verify the generated checksum from the build directory:

```bash
cd build
shasum -a 256 -c SHA256SUMS
```

## Developer ID release

For a public macOS release that opens without Gatekeeper warnings, build with a
Developer ID certificate and notarize before uploading:

```bash
export DEVELOPER_ID_APPLICATION="Developer ID Application: Example (TEAMID)"
export NOTARY_KEYCHAIN_PROFILE="bettermaigc-notary"
./scripts/notarize-app.sh
```

## GitHub release

Create an annotated tag, push it, and attach the generated archive:

```bash
git tag -a v0.1.0 -m "v0.1.0"
git push origin v0.1.0
gh release create v0.1.0 \
  build/BetterMaigc-v0.1.0-macos.dmg \
  build/BetterMaigc-v0.1.0-macos.zip \
  build/SHA256SUMS \
  --repo llfzzz/BetterMagic \
  --title "BetterMaigc v0.1.0" \
  --notes-file CHANGELOG.md
```
