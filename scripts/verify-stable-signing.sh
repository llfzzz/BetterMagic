#!/bin/zsh
set -euo pipefail

APP_PATH="${1:-/Applications/BetterMagic.app}"
BUNDLE_ID="com.bettermagic.BetterMagic"

if [[ ! -d "$APP_PATH" ]]; then
    echo "Missing app bundle: $APP_PATH" >&2
    exit 1
fi

codesign --verify --deep --strict "$APP_PATH"
requirement="$(codesign -d -r- "$APP_PATH" 2>&1)"

if [[ "$requirement" == *'cdhash H"'* ]]; then
    echo "Unstable ad-hoc signature detected: $requirement" >&2
    exit 1
fi

if [[ "$requirement" != *"identifier \"$BUNDLE_ID\""* ]] ||
   [[ "$requirement" != *"anchor apple generic"* ]]; then
    echo "Expected a stable Apple certificate requirement: $requirement" >&2
    exit 1
fi

echo "Stable signing requirement verified for $APP_PATH"
