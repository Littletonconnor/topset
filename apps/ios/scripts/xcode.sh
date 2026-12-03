#!/usr/bin/env bash
# Builds the app or runs the TopsetKit tests on an iPhone simulator.
#
#   scripts/xcode.sh build   build the Topset app
#   scripts/xcode.sh test    run every TopsetKit test, warnings as errors
#
# On a machine without Xcode (Linux CI, cloud agents) it says so and exits 0,
# because the macOS CI job is where these steps are proven for those changes.
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "ios: skipped, xcodebuild is not installed (needs a Mac with Xcode 26)."
  exit 0
fi

# The first available iPhone simulator, by its id, so the script does not
# depend on which device names this Xcode ships with.
simulator_id=$(xcrun simctl list devices available --json |
  python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
ids = [d["udid"] for runtime, ds in devices.items() if "iOS" in runtime
       for d in ds if d["name"].lower().startswith("iphone")]
print(ids[0] if ids else "")
')
if [[ -z "$simulator_id" ]]; then
  echo "ios: no iPhone simulator found. Install an iOS runtime in Xcode › Settings › Components." >&2
  exit 1
fi

derived_data="$PWD/build/DerivedData"
destination="platform=iOS Simulator,id=$simulator_id"

case "${1:-}" in
  build)
    xcodebuild build -quiet \
      -project Topset.xcodeproj -scheme Topset \
      -destination "$destination" -derivedDataPath "$derived_data" \
      CODE_SIGNING_ALLOWED=NO
    ;;
  test)
    cd Packages/TopsetKit
    xcodebuild test -quiet \
      -scheme TopsetKit \
      -destination "$destination" -derivedDataPath "$derived_data" \
      SWIFT_TREAT_WARNINGS_AS_ERRORS=YES
    ;;
  *)
    echo "usage: scripts/xcode.sh build|test" >&2
    exit 64
    ;;
esac
