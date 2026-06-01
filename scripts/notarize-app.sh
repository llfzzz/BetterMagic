#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${DEVELOPER_ID_APPLICATION:?Set DEVELOPER_ID_APPLICATION to the Developer ID Application certificate name}"
: "${NOTARY_KEYCHAIN_PROFILE:?Set NOTARY_KEYCHAIN_PROFILE to a notarytool keychain profile}"

CODE_SIGN_IDENTITY="$DEVELOPER_ID_APPLICATION" "$ROOT/scripts/build-app.sh" release

APP="$ROOT/build/BetterMaigc.app"
ARCHIVE="$ROOT/build/BetterMaigc.zip"
rm -f "$ARCHIVE"
ditto -c -k --keepParent "$APP" "$ARCHIVE"

xcrun notarytool submit "$ARCHIVE" \
  --keychain-profile "$NOTARY_KEYCHAIN_PROFILE" \
  --wait
xcrun stapler staple "$APP"
xcrun stapler validate "$APP"
codesign --verify --deep --strict "$APP"
spctl --assess --type execute --verbose "$APP"

echo "Notarized $APP"

