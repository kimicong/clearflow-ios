#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -d .build/ClearFlow.xcarchive ]]; then
  echo "Missing .build/ClearFlow.xcarchive. Run scripts/archive.sh first." >&2
  exit 1
fi
xcodebuild -exportArchive -archivePath .build/ClearFlow.xcarchive -exportPath .build/AppStoreUpload -exportOptionsPlist AppStore/ExportOptions.plist
