#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIGURATION="${1:-release}"
SIGN_IDENTITY="${CODE_SIGN_IDENTITY:--}"
APP="$ROOT/build/BetterMagic.app"
SPARKLE_FRAMEWORK="$ROOT/.build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework"

cd "$ROOT"
swift build \
  -c "$CONFIGURATION" \
  --product BetterMagic \
  -Xlinker -rpath \
  -Xlinker @executable_path/../Frameworks
BIN_DIR="$(swift build -c "$CONFIGURATION" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"
cp "$ROOT/Support/Info.plist" "$APP/Contents/Info.plist"
cp "$BIN_DIR/BetterMagic" "$APP/Contents/MacOS/BetterMagic"
iconutil -c icns "$ROOT/Support/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"
if [[ ! -d "$SPARKLE_FRAMEWORK" ]]; then
  echo "Missing Sparkle framework artifact: $SPARKLE_FRAMEWORK" >&2
  echo "Run swift package resolve or swift build to download Sparkle." >&2
  exit 1
fi
ditto "$SPARKLE_FRAMEWORK" "$APP/Contents/Frameworks/Sparkle.framework"

if [[ "$SIGN_IDENTITY" == "-" ]]; then
  codesign --force --deep --sign - "$APP"
else
  codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
fi

codesign --verify --deep --strict "$APP"
echo "Built $APP"
