#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
simulator="${SIMULATOR:-iPhone 18 Pro}"
budget_ms="${LAUNCH_BUDGET_MS:-400}"
derived="${DERIVED_DATA:-$TMPDIR/NoteAppDerivedData}/Release"
bundle_id="com.darendanganan.NoteApp"

xcrun simctl boot "$simulator" 2>/dev/null || true
xcodebuild build -quiet -project NoteApp.xcodeproj -scheme NoteApp -configuration Release \
  -destination "platform=iOS Simulator,name=$simulator" -derivedDataPath "$derived"
xcrun simctl install "$simulator" "$derived/Build/Products/Release-iphonesimulator/NoteApp.app"

samples=()
for run in 1 2 3 4 5 6; do
  xcrun simctl terminate "$simulator" "$bundle_id" 2>/dev/null || true
  sleep 1
  ms=$( { timeout 6 xcrun simctl launch --console-pty "$simulator" "$bundle_id" -uiTesting -resetStore -reportLaunchTime 2>&1 || true; } \
    | grep -m1 LAUNCH_MS | awk '{print $2}' | tr -d '\r')
  (( run == 1 )) && continue
  samples+=("$ms")
done
xcrun simctl terminate "$simulator" "$bundle_id" 2>/dev/null || true

sorted=(${(n)samples})
median=${sorted[3]}
echo "Cold launch to first screen (ms): ${samples[*]} · median $median · budget $budget_ms"
(( median < budget_ms ))
