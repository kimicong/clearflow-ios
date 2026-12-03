#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
npm ci
npm run build
xcodegen generate
xcodebuild -quiet -project ClearFlow.xcodeproj -scheme ClearFlow -configuration Release -destination 'generic/platform=iOS' -archivePath .build/ClearFlow.xcarchive -allowProvisioningUpdates archive
