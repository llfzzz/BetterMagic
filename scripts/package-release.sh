#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
INFO_PLIST="$ROOT/Support/Info.plist"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$INFO_PLIST")"
APP_NAME="BetterMaigc"
APP="$ROOT/build/$APP_NAME.app"
ARCHIVE="$ROOT/build/$APP_NAME-v$VERSION-macos.zip"
DMG_ROOT="$ROOT/build/dmgroot"
DMG="$ROOT/build/$APP_NAME-v$VERSION-macos.dmg"
CHECKSUMS="$ROOT/build/SHA256SUMS"

"$ROOT/scripts/build-app.sh" release

rm -rf "$DMG_ROOT"
rm -f "$ARCHIVE" "$DMG" "$CHECKSUMS"
ditto -c -k --keepParent --norsrc --noextattr --noqtn --noacl "$APP" "$ARCHIVE"
mkdir -p "$DMG_ROOT"
ditto --norsrc --noextattr --noqtn --noacl "$APP" "$DMG_ROOT/$APP_NAME.app"
ln -s /Applications "$DMG_ROOT/Applications"
hdiutil create \
  -volname "$APP_NAME v$VERSION" \
  -srcfolder "$DMG_ROOT" \
  -ov \
  -format UDZO \
  "$DMG"
rm -rf "$DMG_ROOT"

(
  cd "$ROOT/build"
  shasum -a 256 "$(basename "$ARCHIVE")" "$(basename "$DMG")" > "$CHECKSUMS"
)

echo "Packaged $ARCHIVE"
echo "Packaged $DMG"
echo "Wrote $CHECKSUMS"
