#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
npm ci
npm run build
xcodegen generate
xcodebuild -quiet -project KeepXClean.xcodeproj -scheme KeepXClean -configuration Release -destination 'generic/platform=iOS' -archivePath .build/KeepXClean.xcarchive -allowProvisioningUpdates archive
