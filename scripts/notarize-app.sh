#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/lib-notary.sh"

require_developer_id_application
CODE_SIGN_IDENTITY="$DEVELOPER_ID_APPLICATION" "$ROOT/scripts/build-app.sh" release

APP="$ROOT/build/BetterMagic.app"
ARCHIVE="$ROOT/build/BetterMagic.zip"
rm -f "$ARCHIVE"
ditto -c -k --keepParent "$APP" "$ARCHIVE"

submit_for_notarization "$ARCHIVE"
staple_and_validate "$APP"
codesign --verify --deep --strict "$APP"
spctl --assess --type execute --verbose "$APP"

echo "Notarized $APP"
