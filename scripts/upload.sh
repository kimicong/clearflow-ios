#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -d .build/KeepXClean.xcarchive ]]; then
  echo "Missing .build/KeepXClean.xcarchive. Run scripts/archive.sh first." >&2
  exit 1
fi
xcodebuild -exportArchive -archivePath .build/KeepXClean.xcarchive -exportPath .build/AppStoreUpload -exportOptionsPlist AppStore/ExportOptions.plist
