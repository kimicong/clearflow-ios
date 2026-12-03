#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -d .build/ClearFlow.xcarchive ]]; then
  echo "Missing .build/ClearFlow.xcarchive. Run scripts/archive.sh first." >&2
  exit 1
fi
OPTIONS=AppStore/ExportOptions.plist
if [[ -n "${ASC_KEY_ID:-}" || -n "${ASC_ISSUER_ID:-}" || -n "${ASC_KEY_PATH:-}" ]]; then
  : "${ASC_KEY_ID:?Set ASC_KEY_ID}"
  : "${ASC_ISSUER_ID:?Set ASC_ISSUER_ID}"
  : "${ASC_KEY_PATH:?Set ASC_KEY_PATH}"
  if [[ ! -f "$ASC_KEY_PATH" ]]; then
    echo "App Store Connect private key not found: $ASC_KEY_PATH" >&2
    exit 1
  fi
  OPTIONS=.build/UploadOptions.plist
  cp AppStore/ExportOptions.plist "$OPTIONS"
  /usr/libexec/PlistBuddy -c "Add :authenticationKeyID string $ASC_KEY_ID" "$OPTIONS"
  /usr/libexec/PlistBuddy -c "Add :authenticationKeyIssuerID string $ASC_ISSUER_ID" "$OPTIONS"
  /usr/libexec/PlistBuddy -c "Add :authenticationKeyPath string $ASC_KEY_PATH" "$OPTIONS"
fi
AUTH=()
if [[ -n "${ASC_KEY_ID:-}" ]]; then
  AUTH=(-authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID" -authenticationKeyPath "$ASC_KEY_PATH")
fi
xcodebuild -exportArchive -archivePath .build/ClearFlow.xcarchive -exportPath .build/AppStoreUpload -exportOptionsPlist "$OPTIONS" "${AUTH[@]}" -allowProvisioningUpdates
