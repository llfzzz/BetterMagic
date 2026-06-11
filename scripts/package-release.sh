#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/lib-notary.sh"
INFO_PLIST="$ROOT/Support/Info.plist"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$INFO_PLIST")"
APP_NAME="BetterMagic"
APP="$ROOT/build/$APP_NAME.app"
ARCHIVE="$ROOT/build/$APP_NAME-v$VERSION-macos.zip"
NOTARY_ARCHIVE="$ROOT/build/$APP_NAME-v$VERSION-notary.zip"
DMG_ROOT="$ROOT/build/dmgroot"
DMG="$ROOT/build/$APP_NAME-v$VERSION-macos.dmg"
RW_DMG="$ROOT/build/$APP_NAME-v$VERSION-macos-rw.dmg"
MOUNT_DIR="$ROOT/build/dmgmount"
CHECKSUMS="$ROOT/build/SHA256SUMS"
VOLUME_NAME="$APP_NAME v$VERSION"
NOTARIZE_RELEASE="${NOTARIZE_RELEASE:-false}"
BUILD_IDENTITY="${DEVELOPER_ID_APPLICATION:-${CODE_SIGN_IDENTITY:--}}"

if [[ "$NOTARIZE_RELEASE" == "true" ]]; then
  require_developer_id_application
  BUILD_IDENTITY="$DEVELOPER_ID_APPLICATION"
fi

CODE_SIGN_IDENTITY="$BUILD_IDENTITY" "$ROOT/scripts/build-app.sh" release

rm -rf "$DMG_ROOT"
rm -rf "$MOUNT_DIR"
rm -f "$ARCHIVE" "$NOTARY_ARCHIVE" "$DMG" "$RW_DMG" "$CHECKSUMS"

if [[ "$NOTARIZE_RELEASE" == "true" ]]; then
  ditto -c -k --keepParent "$APP" "$NOTARY_ARCHIVE"
  submit_for_notarization "$NOTARY_ARCHIVE"
  staple_and_validate "$APP"
  codesign --verify --deep --strict "$APP"
  spctl --assess --type execute --verbose "$APP"
fi

ditto -c -k --keepParent --norsrc --noextattr --noqtn --noacl "$APP" "$ARCHIVE"
mkdir -p "$DMG_ROOT/.background"
ditto --norsrc --noextattr --noqtn --noacl "$APP" "$DMG_ROOT/$APP_NAME.app"
ln -s /Applications "$DMG_ROOT/Applications"

python3 - "$DMG_ROOT/.background/background.png" <<'PY'
import math
import struct
import sys
import zlib

path = sys.argv[1]
width, height = 640, 360
pixels = bytearray(width * height * 3)

def put(x, y, color):
    if 0 <= x < width and 0 <= y < height:
        i = (y * width + x) * 3
        pixels[i:i + 3] = bytes(color)

def get(x, y):
    i = (y * width + x) * 3
    return pixels[i], pixels[i + 1], pixels[i + 2]

def blend(x, y, color, alpha):
    if 0 <= x < width and 0 <= y < height:
        old = get(x, y)
        put(x, y, tuple(round(old[i] * (1 - alpha) + color[i] * alpha) for i in range(3)))

def dist_to_segment(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    if dx == 0 and dy == 0:
        return math.hypot(px - ax, py - ay)
    t = max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy))

def in_triangle(px, py, a, b, c):
    def sign(p1, p2, p3):
        return (p1[0] - p3[0]) * (p2[1] - p3[1]) - (p2[0] - p3[0]) * (p1[1] - p3[1])
    d1 = sign((px, py), a, b)
    d2 = sign((px, py), b, c)
    d3 = sign((px, py), c, a)
    return not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))

for y in range(height):
    t = y / max(1, height - 1)
    for x in range(width):
        vignette = 1 - min(0.12, math.hypot((x - width / 2) / width, (y - height / 2) / height) * 0.16)
        r = round((248 * (1 - t) + 229 * t) * vignette)
        g = round((251 * (1 - t) + 236 * t) * vignette)
        b = round((255 * (1 - t) + 245 * t) * vignette)
        put(x, y, (r, g, b))

arrow = (52, 111, 196)
for y in range(128, 214):
    for x in range(236, 408):
        if dist_to_segment(x, y, 252, 172, 382, 172) <= 6:
            blend(x, y, arrow, 0.72)
        if in_triangle(x, y, (382, 146), (382, 198), (420, 172)):
            blend(x, y, arrow, 0.72)

for cx in (180, 460):
    for y in range(88, 256):
        for x in range(cx - 84, cx + 84):
            d = math.hypot((x - cx) / 90, (y - 172) / 78)
            if d < 1:
                blend(x, y, (255, 255, 255), 0.22 * (1 - d))

raw = bytearray()
for y in range(height):
    raw.append(0)
    start = y * width * 3
    raw.extend(pixels[start:start + width * 3])

def chunk(kind, data):
    body = kind + data
    return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xffffffff)

png = (
    b"\x89PNG\r\n\x1a\n"
    + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
    + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    + chunk(b"IEND", b"")
)

with open(path, "wb") as fh:
    fh.write(png)
PY

hdiutil create \
  -volname "$VOLUME_NAME" \
  -srcfolder "$DMG_ROOT" \
  -ov \
  -format UDRW \
  -fs HFS+ \
  "$RW_DMG"

mkdir -p "$MOUNT_DIR"
DEVICE="$(hdiutil attach "$RW_DMG" -readwrite -noverify -noautoopen -mountpoint "$MOUNT_DIR" | awk '/Apple_HFS/ {print $1; exit}')"

cleanup_mount() {
  if [[ -n "${DEVICE:-}" ]]; then
    hdiutil detach "$DEVICE" >/dev/null 2>&1 || true
  fi
}
trap cleanup_mount EXIT

LAYOUT_SCRIPT="$ROOT/build/apply-dmg-layout.applescript"
cat > "$LAYOUT_SCRIPT" <<OSA
set mountedFolder to POSIX file "$MOUNT_DIR" as alias
set backgroundImage to POSIX file "$MOUNT_DIR/.background/background.png" as alias
tell application "Finder"
  open mountedFolder
  delay 1
  set current view of container window of mountedFolder to icon view
  set toolbar visible of container window of mountedFolder to false
  set statusbar visible of container window of mountedFolder to false
  set the bounds of container window of mountedFolder to {100, 100, 740, 460}
  set viewOptions to the icon view options of container window of mountedFolder
  set arrangement of viewOptions to not arranged
  set icon size of viewOptions to 128
  set background picture of viewOptions to backgroundImage
  set position of item "$APP_NAME.app" of mountedFolder to {180, 190}
  set position of item "Applications" of mountedFolder to {460, 190}
  close container window of mountedFolder
  open mountedFolder
  update mountedFolder without registering applications
  delay 2
end tell
OSA

set +e
osascript "$LAYOUT_SCRIPT" &
LAYOUT_PID=$!
LAYOUT_STATUS=0
for _ in {1..20}; do
  if ! kill -0 "$LAYOUT_PID" >/dev/null 2>&1; then
    wait "$LAYOUT_PID"
    LAYOUT_STATUS=$?
    break
  fi
  sleep 1
done
if kill -0 "$LAYOUT_PID" >/dev/null 2>&1; then
  kill "$LAYOUT_PID" >/dev/null 2>&1 || true
  wait "$LAYOUT_PID" >/dev/null 2>&1 || true
  LAYOUT_STATUS=124
fi
rm -f "$LAYOUT_SCRIPT"
set -e

if [[ "$LAYOUT_STATUS" -ne 0 ]]; then
  echo "Warning: Finder DMG layout could not be applied in this environment." >&2
fi

sync
cleanup_mount
trap - EXIT

hdiutil convert "$RW_DMG" \
  -format UDZO \
  -imagekey zlib-level=9 \
  -o "$DMG"

if [[ "$BUILD_IDENTITY" == Developer\ ID\ Application:* ]]; then
  codesign --force --timestamp --sign "$BUILD_IDENTITY" "$DMG"
  codesign --verify --strict "$DMG"
fi

if [[ "$NOTARIZE_RELEASE" == "true" ]]; then
  submit_for_notarization "$DMG"
  staple_and_validate "$DMG"
  spctl --assess --type open --context context:primary-signature --verbose "$DMG"
fi

rm -rf "$DMG_ROOT"
rm -rf "$MOUNT_DIR"
rm -f "$RW_DMG" "$NOTARY_ARCHIVE"

(
  cd "$ROOT/build"
  shasum -a 256 "$(basename "$ARCHIVE")" "$(basename "$DMG")" > "$CHECKSUMS"
)

echo "Packaged $ARCHIVE"
echo "Packaged $DMG"
echo "Wrote $CHECKSUMS"
