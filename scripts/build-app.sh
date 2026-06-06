#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIGURATION="${1:-release}"
SIGN_IDENTITY="${CODE_SIGN_IDENTITY:--}"
APP="$ROOT/build/BetterMagic.app"

cd "$ROOT"
swift build -c "$CONFIGURATION" --product BetterMagic
BIN_DIR="$(swift build -c "$CONFIGURATION" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$ROOT/Support/Info.plist" "$APP/Contents/Info.plist"
cp "$BIN_DIR/BetterMagic" "$APP/Contents/MacOS/BetterMagic"
iconutil -c icns "$ROOT/Support/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"

if [[ "$SIGN_IDENTITY" == "-" ]]; then
  codesign --force --deep --sign - "$APP"
else
  codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
fi

codesign --verify --deep --strict "$APP"
echo "Built $APP"
