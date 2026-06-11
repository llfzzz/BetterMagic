#!/bin/zsh
set -euo pipefail

notary_auth_args() {
  NOTARY_ARGS=()
  if [[ -n "${NOTARY_KEYCHAIN_PROFILE:-}" ]]; then
    NOTARY_ARGS=(--keychain-profile "$NOTARY_KEYCHAIN_PROFILE")
  elif [[ -n "${APP_STORE_CONNECT_API_KEY_PATH:-}" &&
          -n "${APP_STORE_CONNECT_KEY_ID:-}" &&
          -n "${APP_STORE_CONNECT_ISSUER_ID:-}" ]]; then
    NOTARY_ARGS=(
      --key "$APP_STORE_CONNECT_API_KEY_PATH"
      --key-id "$APP_STORE_CONNECT_KEY_ID"
      --issuer "$APP_STORE_CONNECT_ISSUER_ID"
    )
  else
    echo "Missing notarization credentials." >&2
    echo "Set NOTARY_KEYCHAIN_PROFILE, or set APP_STORE_CONNECT_API_KEY_PATH, APP_STORE_CONNECT_KEY_ID, and APP_STORE_CONNECT_ISSUER_ID." >&2
    exit 1
  fi
}

submit_for_notarization() {
  local artifact="$1"
  notary_auth_args
  xcrun notarytool submit "$artifact" "${NOTARY_ARGS[@]}" --wait
}

staple_and_validate() {
  local artifact="$1"
  xcrun stapler staple "$artifact"
  xcrun stapler validate "$artifact"
}

require_developer_id_application() {
  : "${DEVELOPER_ID_APPLICATION:?Set DEVELOPER_ID_APPLICATION to the Developer ID Application certificate name}"
  if [[ "$DEVELOPER_ID_APPLICATION" != Developer\ ID\ Application:* ]]; then
    echo "DEVELOPER_ID_APPLICATION must be a Developer ID Application identity." >&2
    exit 1
  fi
}
