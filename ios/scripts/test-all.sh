#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
destination="platform=iOS Simulator,name=${SIMULATOR:-iPhone 18 Pro}"
derived="${DERIVED_DATA:-$TMPDIR/NoteAppDerivedData}"
plan="${1:-NoteApp}"

summary() {
  sed "s/\x1b\[[0-9;]*m//g" | grep -E "Test run with|Executed [0-9]+ test|measured \[|error:|TEST (SUCCEEDED|FAILED)" | awk '!seen[$0]++' || true
}

for package in Packages/*/Package.swift; do
  dir="${package:h}"
  module="${dir:t}"
  scheme="$module"
  if (cd "$dir" && xcodebuild -list 2>/dev/null | grep -q "${module}-Package"); then
    scheme="${module}-Package"
  fi
  perf_targets=( "$dir"/Tests/*PerformanceTests(N:t) )
  filters=()
  if [[ "$plan" == "PerformanceTests" ]]; then
    (( ${#perf_targets} == 0 )) && continue
    for t in $perf_targets; do filters+=("-only-testing:$t"); done
  else
    for t in $perf_targets; do filters+=("-skip-testing:$t"); done
  fi
  echo "▸ $module"
  (cd "$dir" && xcodebuild test -scheme "$scheme" -destination "$destination" -derivedDataPath "$derived/$module" $filters) 2>&1 | summary
done

echo "▸ NoteApp ($plan plan)"
xcodebuild test -project NoteApp.xcodeproj -scheme NoteApp -testPlan "$plan" -destination "$destination" -derivedDataPath "$derived/NoteApp" 2>&1 | summary
