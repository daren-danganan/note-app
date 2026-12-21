#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
destination="platform=iOS Simulator,name=${SIMULATOR:-iPhone 18 Pro}"
derived="${DERIVED_DATA:-$TMPDIR/NoteAppDerivedData}"

echo "▸ PerformanceTests plan (Release, debugger detached, compared with stored baselines)"
xcodebuild test -project NoteApp.xcodeproj -scheme NoteAppPerformance -destination "$destination" -derivedDataPath "$derived/Performance" 2>&1 \
  | sed "s/\x1b\[[0-9;]*m//g" \
  | grep -E "measured \[|error:|TEST (SUCCEEDED|FAILED)" \
  | sed -E "s/^.*Test Case '-\[([^]]+)\]' measured \[([^]]+)\] average: ([0-9.]+), relative standard deviation: ([0-9.]+%).*baselineAverage: ([0-9.]*).*/\1 · \2 · \3 (±\4) · baseline \5/" \
  | awk '!seen[$0]++' || true
