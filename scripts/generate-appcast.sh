#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
INFO_PLIST="$ROOT/Support/Info.plist"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$INFO_PLIST")"
TAG="${1:-v$VERSION}"
ARCHIVE="$ROOT/build/BetterMagic-v$VERSION-macos.zip"
APPCAST_DIR="${APPCAST_DIR:-$ROOT/build/appcast}"
PAGES_DIR="${PAGES_DIR:-$ROOT/build/pages}"
SPARKLE_TOOLS_DIR="${SPARKLE_TOOLS_DIR:-$ROOT/.build/artifacts/sparkle/Sparkle/bin}"
GENERATE_APPCAST="$SPARKLE_TOOLS_DIR/generate_appcast"
DOWNLOAD_URL_PREFIX="https://github.com/llfzzz/BetterMagic/releases/download/$TAG/"

: "${SPARKLE_ED_PRIVATE_KEY:?Set SPARKLE_ED_PRIVATE_KEY to the Sparkle EdDSA private key}"

if [[ ! -f "$ARCHIVE" ]]; then
  echo "Missing update archive: $ARCHIVE" >&2
  exit 1
fi

if [[ ! -x "$GENERATE_APPCAST" ]]; then
  echo "Missing Sparkle generate_appcast tool: $GENERATE_APPCAST" >&2
  echo "Run swift package resolve to download Sparkle artifacts." >&2
  exit 1
fi

rm -rf "$APPCAST_DIR" "$PAGES_DIR"
mkdir -p "$APPCAST_DIR" "$PAGES_DIR"
cp "$ARCHIVE" "$APPCAST_DIR/"
cat > "$APPCAST_DIR/BetterMagic-v$VERSION-macos.md" <<NOTES
# BetterMagic v$VERSION

See the GitHub release for full notes:
$DOWNLOAD_URL_PREFIX
NOTES

echo "$SPARKLE_ED_PRIVATE_KEY" | "$GENERATE_APPCAST" \
  --ed-key-file - \
  --download-url-prefix "$DOWNLOAD_URL_PREFIX" \
  --maximum-deltas 0 \
  --embed-release-notes \
  -o "$APPCAST_DIR/appcast.xml" \
  "$APPCAST_DIR"

if ! grep -q 'sparkle:edSignature=' "$APPCAST_DIR/appcast.xml"; then
  echo "Generated appcast is missing Sparkle EdDSA signatures." >&2
  exit 1
fi

cp "$APPCAST_DIR/appcast.xml" "$PAGES_DIR/appcast.xml"
touch "$PAGES_DIR/.nojekyll"
echo "Generated $APPCAST_DIR/appcast.xml"
echo "Prepared $PAGES_DIR for GitHub Pages"
