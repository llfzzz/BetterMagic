#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_PATH="${APP_PATH:-$ROOT_DIR/build/BetterMagic.app}"
EXECUTABLE_PATH="$APP_PATH/Contents/MacOS/BetterMagic"
WAIT_SECONDS="${1:-5}"
REPORTS_DIR="$HOME/Library/Logs/DiagnosticReports"

if [[ ! -x "$EXECUTABLE_PATH" ]]; then
    echo "Missing app executable: $EXECUTABLE_PATH" >&2
    exit 1
fi

pkill -f "$EXECUTABLE_PATH" >/dev/null 2>&1 || true
sleep 1

before_count="$(find "$REPORTS_DIR" -maxdepth 1 -name 'BetterMagic-*.ips' -mmin -2 | wc -l | tr -d ' ')"
open "$APP_PATH"
sleep "$WAIT_SECONDS"

if ! pgrep -f "$EXECUTABLE_PATH" >/dev/null; then
    echo "BetterMagic exited during the ${WAIT_SECONDS}s smoke test" >&2
    exit 1
fi

after_count="$(find "$REPORTS_DIR" -maxdepth 1 -name 'BetterMagic-*.ips' -mmin -2 | wc -l | tr -d ' ')"
if (( after_count > before_count )); then
    echo "A new BetterMagic crash report was created during the smoke test" >&2
    exit 1
fi

echo "BetterMagic remained alive for ${WAIT_SECONDS}s"
