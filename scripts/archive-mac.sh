#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
npm ci
npm run build
xcodegen generate
xcodebuild -quiet -project ClearFlow.xcodeproj -scheme ClearFlowMac -configuration Release -destination 'generic/platform=macOS' -archivePath .build/ClearFlowMac.xcarchive -allowProvisioningUpdates archive
