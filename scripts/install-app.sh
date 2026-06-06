#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE_APP="$ROOT/build/BetterMagic.app"
DESTINATION_APP="/Applications/BetterMagic.app"
BUNDLE_ID="com.bettermagic.BetterMagic"
RESET_ACCESSIBILITY=false

if [[ "${1:-}" == "--reset-accessibility" ]]; then
    RESET_ACCESSIBILITY=true
elif [[ $# -gt 0 ]]; then
    echo "Usage: $0 [--reset-accessibility]" >&2
    exit 1
fi

SIGN_IDENTITY="${CODE_SIGN_IDENTITY:-}"
if [[ -z "$SIGN_IDENTITY" ]]; then
    SIGN_IDENTITY="$(
        security find-identity -v -p codesigning |
            sed -n 's/.*"\(Apple Development:[^"]*\)".*/\1/p' |
            head -n 1
    )"
fi

if [[ -z "$SIGN_IDENTITY" ]]; then
    echo "Missing Apple Development signing identity." >&2
    echo "Install a development certificate or set CODE_SIGN_IDENTITY explicitly." >&2
    exit 1
fi

echo "Signing local installation with: $SIGN_IDENTITY"
CODE_SIGN_IDENTITY="$SIGN_IDENTITY" "$ROOT/scripts/build-app.sh" release

pkill -x BetterMagic >/dev/null 2>&1 || true
rm -rf "$DESTINATION_APP"
ditto "$SOURCE_APP" "$DESTINATION_APP"
"$ROOT/scripts/verify-stable-signing.sh" "$DESTINATION_APP"

if [[ "$RESET_ACCESSIBILITY" == true ]]; then
    tccutil reset Accessibility "$BUNDLE_ID"
    echo "Reset the previous Accessibility permission record."
fi

open "$DESTINATION_APP"
echo "Installed and opened $DESTINATION_APP"
