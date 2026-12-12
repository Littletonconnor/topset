#!/usr/bin/env bash
# Builds the app, runs the TopsetKit tests, or screenshots the app, on an
# iPhone simulator.
#
#   scripts/xcode.sh boot          boot the simulator; CI runs it in the
#                                  background so the boot overlaps the compile
#   scripts/xcode.sh build         build the Topset app, warnings as errors
#   scripts/xcode.sh test          build the app and run every TopsetKit test,
#                                  warnings as errors
#   scripts/xcode.sh screenshots   launch the built app and save light and dark
#                                  screenshots to build/screenshots
#   scripts/xcode.sh run [--seed week3]
#                                  build, install and open the app on the
#                                  simulator, optionally with a seeded lifter
#   scripts/xcode.sh logs          stream the app's log (subsystem
#                                  app.topset.Topset) from the simulator
#
# The Xcode named in the repo's .xcode-version is used when it is installed
# as /Applications/Xcode_<version>.app (as on GitHub's macOS runners);
# otherwise the selected Xcode is used, with a note.
#
# On a machine without Xcode (Linux CI, cloud agents) it says so and exits 0,
# because the macOS CI job is where these steps are proven for those changes.
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "ios: skipped, xcodebuild is not installed (needs a Mac with Xcode 26)."
  exit 0
fi

pinned=$(tr -d '[:space:]' <../../.xcode-version)
if [[ -z "${DEVELOPER_DIR:-}" && -d "/Applications/Xcode_$pinned.app" ]]; then
  export DEVELOPER_DIR="/Applications/Xcode_$pinned.app/Contents/Developer"
fi
selected=$(xcodebuild -version | sed -n 's/^Xcode //p')
if [[ "$selected" != "$pinned" ]]; then
  echo "ios: note: using Xcode $selected; .xcode-version pins $pinned."
fi

# An iPhone simulator on the newest installed iOS runtime, by its id, so the
# script does not depend on which device names this Xcode ships with. The
# newest runtime is the one the selected Xcode's SDK matches. Only the steps
# that run something look it up: while a simulator boots, CoreSimulator
# answers slowly, and compiling must not wait for it.
find_simulator() {
  simulator_id=$(xcrun simctl list devices available --json |
    python3 -c '
import json, re, sys
devices = json.load(sys.stdin)["devices"]
def version(runtime):
    return [int(n) for n in re.findall(r"\d+", runtime.split("iOS")[-1])]
ios = sorted((r for r in devices if "iOS" in r), key=version, reverse=True)
ids = [d["udid"] for r in ios for d in devices[r] if d["name"].lower().startswith("iphone")]
print(ids[0] if ids else "")
')
  if [[ -z "$simulator_id" ]]; then
    echo "ios: no iPhone simulator found. Install an iOS runtime in Xcode › Settings › Components." >&2
    exit 1
  fi
  destination="platform=iOS Simulator,arch=arm64,id=$simulator_id"
}

derived_data="$PWD/build/DerivedData"

# Builds target any simulator rather than a particular one, so they never
# touch CoreSimulator and run at full speed while the simulator boots.
# ARCHS keeps that to Apple silicon, the only kind of Mac that builds Topset.
build_destination="generic/platform=iOS Simulator"

# One set of settings for the tests and the app build. Xcode builds remote
# packages with warnings suppressed, a flag the Swift driver refuses next to
# warnings-as-errors; turning suppression off lets both apply, so Apple's
# runtime packages must build warning-free too. Compilation caching keeps
# every compiler output in DerivedData/CompilationCache.noindex keyed by its
# inputs, so CI can restore that folder and skip unchanged files even after a
# fresh checkout. The index store only serves Xcode's editor, so
# command-line builds skip it.
settings=(
  ARCHS=arm64
  CODE_SIGNING_ALLOWED=NO
  SWIFT_TREAT_WARNINGS_AS_ERRORS=YES SWIFT_SUPPRESS_WARNINGS=NO
  COMPILATION_CACHE_ENABLE_CACHING=YES
  COMPILER_INDEX_STORE_ENABLE=NO
)

# Boots the simulator unless it is already up. xcodebuild leaves a simulator
# it did not boot itself running, so the screenshots find it ready.
boot() {
  xcrun simctl boot "$simulator_id" 2>/dev/null || true
  xcrun simctl bootstatus "$simulator_id" -b >/dev/null
}

case "${1:-}" in
  boot)
    find_simulator
    boot
    echo "ios: simulator $simulator_id is booted"
    ;;
  build)
    xcodebuild build -quiet \
      -project Topset.xcodeproj -scheme Topset \
      -destination "$build_destination" -derivedDataPath "$derived_data" \
      -IDEBuildingContinueBuildingAfterErrors=YES \
      "${settings[@]}"
    echo "ios: app built in ${SECONDS}s"
    ;;
  test)
    # The Topset scheme lists every TopsetKit test target beside the app
    # (check:repo keeps the list complete), so one build-for-testing compiles
    # the app, the widget extension and every test once. It targets any
    # simulator, so it never waits for one to boot. The tests then run on the
    # one booted simulator rather than on clones, which would each boot from
    # cold; Swift Testing still runs them in parallel.
    # -quiet hides why a test failed or the runner crashed, so on failure
    # the result bundle's summary prints each failure's message.
    xcodebuild build-for-testing -quiet \
      -project Topset.xcodeproj -scheme Topset \
      -destination "$build_destination" -derivedDataPath "$derived_data" \
      -IDEBuildingContinueBuildingAfterErrors=YES \
      "${settings[@]}"
    echo "ios: app and tests compiled, ${SECONDS}s in"
    find_simulator
    results="$derived_data/../TestResults.xcresult"
    rm -rf "$results"
    if ! xcodebuild test-without-building -quiet \
      -project Topset.xcodeproj -scheme Topset \
      -destination "$destination" -derivedDataPath "$derived_data" \
      -resultBundlePath "$results" \
      -parallel-testing-enabled NO \
      "${settings[@]}"; then
      xcrun xcresulttool get test-results summary --path "$results" --compact || true
      exit 65
    fi
    echo "ios: tests passed, ${SECONDS}s in"
    ;;
  screenshots)
    app="$derived_data/Build/Products/Debug-iphonesimulator/Topset.app"
    if [[ ! -d "$app" ]]; then
      echo "ios: no app at $app; run scripts/xcode.sh build first." >&2
      exit 1
    fi
    out="$PWD/build/screenshots"
    rm -rf "$out"
    mkdir -p "$out"
    find_simulator
    boot
    # A fixed status bar, so screenshots differ only when the app does.
    xcrun simctl status_bar "$simulator_id" override --time 9:41 \
      --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
    xcrun simctl install "$simulator_id" "$app"
    for appearance in light dark; do
      xcrun simctl ui "$simulator_id" appearance "$appearance"
      xcrun simctl terminate "$simulator_id" app.topset.Topset 2>/dev/null || true
      xcrun simctl launch "$simulator_id" app.topset.Topset >/dev/null
      sleep 4
      xcrun simctl io "$simulator_id" screenshot --type=png "$out/first-run-$appearance.png" >/dev/null
    done
    echo "ios: screenshots in $out"
    ;;
  run)
    find_simulator
    seed=()
    if [[ "${2:-}" == "--seed" ]]; then
      # Debug builds read -TopsetSeed and load that lifter into an empty
      # store; erase the simulator's copy first so the seed always lands.
      seed=(-TopsetSeed "${3:?--seed needs a name, such as week3}")
    fi
    xcodebuild build -quiet \
      -project Topset.xcodeproj -scheme Topset \
      -destination "$destination" -derivedDataPath "$derived_data" \
      CODE_SIGNING_ALLOWED=NO
    app="$derived_data/Build/Products/Debug-iphonesimulator/Topset.app"
    xcrun simctl boot "$simulator_id" 2>/dev/null || true
    open -a Simulator
    xcrun simctl bootstatus "$simulator_id" -b >/dev/null
    if [[ ${#seed[@]} -gt 0 ]]; then
      xcrun simctl uninstall "$simulator_id" app.topset.Topset 2>/dev/null || true
    fi
    xcrun simctl install "$simulator_id" "$app"
    xcrun simctl terminate "$simulator_id" app.topset.Topset 2>/dev/null || true
    xcrun simctl launch "$simulator_id" app.topset.Topset ${seed[@]+"${seed[@]}"}
    echo "ios: Topset is running. pnpm ios:logs streams its log."
    ;;
  logs)
    find_simulator
    xcrun simctl spawn "$simulator_id" log stream --level debug --style compact \
      --predicate 'subsystem == "app.topset.Topset"'
    ;;
  *)
    echo "usage: scripts/xcode.sh boot|build|test|screenshots|run [--seed name]|logs" >&2
    exit 64
    ;;
esac
