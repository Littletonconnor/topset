#!/usr/bin/env bash
# Builds the app, runs the TopsetKit tests, or screenshots the app, on an
# iPhone simulator.
#
#   scripts/xcode.sh build         build the Topset app, warnings as errors
#   scripts/xcode.sh test          build the app and the TopsetKit tests in one
#                                  pass, then run the tests without booting a
#                                  simulator, warnings as errors: every one, or
#                                  the targets ONLY_TESTING names (from
#                                  scripts/swiftTests.ts; "none" builds the
#                                  app alone)
#   scripts/xcode.sh screenshots   launch the built app onto each screen and
#                                  save light and dark screenshots of every
#                                  one to build/screenshots, then the main
#                                  screens on an iPad (ipad/)
#   scripts/xcode.sh store         save the five App Store screenshots, dark,
#                                  on a 6.3-inch iPhone with a lifter whose
#                                  weeks are all done (DemoSeed+Store.swift),
#                                  to build/screenshots/app-store
#   scripts/xcode.sh sweep         open every screen in light, dark and the
#                                  largest text with Apple's accessibility
#                                  audit (TopsetUITests), keep the screenshots
#                                  in build/sweep, and fail on SwiftUI runtime
#                                  warnings or errors in the app's log; in CI,
#                                  print each screenshot and audit into the
#                                  job log for `pnpm ios:shots`
#   scripts/xcode.sh journey [Tests...]
#                                  tap a new lifter's first day through, from
#                                  Welcome to History, with no AI
#                                  (FirstWeekJourneyTests), open every ⋯
#                                  menu (MenuPlacementTests), check Today's
#                                  Start is in view (TodayStartTests) and
#                                  History's search opens (HistorySearchTests),
#                                  open a friend's
#                                  lift (FriendPagesTests), log every kind of
#                                  lift and end the app mid-set
#                                  (LiveWorkoutJourneyTests), into build/journey;
#                                  name classes to run those alone
#   scripts/xcode.sh month         live four weeks in the app against the real
#                                  API with a signal that comes and goes
#                                  (LiveMonthTests), on a clock the test turns;
#                                  pictures, words and logs go to build/month.
#                                  Needs Node, pnpm install and a Postgres
#                                  named by TEST_DATABASE_ADMIN_URL
#                                  (month.yml plays it on Sunday nights)
#   scripts/xcode.sh lifters       copies of the test lifters sign out and in,
#                                  move phones, type a weight ten times too
#                                  heavy and run out of space, the same way
#                                  (LifterChecksTests); into build/lifters
#   scripts/xcode.sh night         a few days each of lifters at the edges: a
#                                  first-timer, a max day in kilograms, a
#                                  program built by hand and six years with
#                                  fifty friends, the same way
#                                  (NightLiftersTests, night.yml); into
#                                  build/night
#   scripts/xcode.sh flows [1-6]   photograph every screen the tour opens,
#                                  scrolled through, each screen one tap from
#                                  it and a workout tapped through, for the
#                                  design canvas (FlowTourTests), into
#                                  build/flows; a shard runs a seventh of it, and
#                                  `duo` the main screens on a wide display
#   scripts/xcode.sh perf          measure the iPhone rows of perf-budgets.json
#                                  and fail on any median over its budget
#   scripts/xcode.sh openings      open the screens a lifter opens most again and
#                                  again in an optimized build, and print how
#                                  long the main thread worked each time and on
#                                  what (OpeningTests, openings.yml); it only
#                                  measures, and Macs differ, so compare two
#                                  builds from one run
#   scripts/xcode.sh run [--seed week3]
#                                  build, install and open the app on the
#                                  simulator, optionally with a seeded lifter:
#                                  week3, first-day, kilograms, mid-workout,
#                                  every-kind, layoff, no-program or year (DemoSeed.swift)
#   scripts/xcode.sh logs          stream the app's log (subsystem
#                                  app.topset.Topset) from the simulator
#   scripts/xcode.sh slowest       build TopsetKit from clean with the
#                                  compiler's type-checking timers on, and
#                                  print the slowest function bodies and
#                                  expressions (build/slowest.log keeps all)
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
# that run something look it up, so compiling never waits for CoreSimulator. An optional pattern
# picks the device by name instead, such as "iphone.*pro max" for the 6.9-inch
# iPhone the App Store screenshots need, or "ipad" for an iPad. Without one,
# $SIMULATOR names the pattern, so a whole CI job can pick its device.
find_simulator() {
  local pattern=${1:-${SIMULATOR:-iphone}}
  simulator_id=$(xcrun simctl list devices available --json |
    python3 -c '
import json, re, sys
pattern = re.compile(sys.argv[1], re.IGNORECASE)
devices = json.load(sys.stdin)["devices"]
def version(runtime):
    return [int(n) for n in re.findall(r"\d+", runtime.split("iOS")[-1])]
ios = sorted((r for r in devices if "iOS" in r), key=version, reverse=True)
ids = [d["udid"] for r in ios for d in devices[r] if pattern.match(d["name"])]
print(ids[0] if ids else "")
' "$pattern")
  if [[ -z "$simulator_id" ]]; then
    echo "ios: no simulator named like \"$pattern\" found. Install an iOS runtime in Xcode › Settings › Components." >&2
    xcrun simctl list devicetypes | grep -i iphone >&2 || true
    exit 1
  fi
  destination="platform=iOS Simulator,arch=arm64,id=$simulator_id"
}

derived_data="$PWD/build/DerivedData"

# The app and the test builds go through Topset.xcworkspace, which holds the
# app project and the TopsetKit package side by side. In it the Topset scheme
# can list the package's test targets, which a scheme in the project alone
# silently drops, so one build compiles every module once for the app, its
# extensions and the tests. Building the package's own scheme and then the
# app compiled every module twice.
workspace=(-workspace Topset.xcworkspace -scheme Topset)

# Builds target any simulator rather than a particular one, so they never
# touch CoreSimulator. Boot one only after the build: on CI's three-core Mac a
# boot beside it stopped the compile for over five minutes.
# ARCHS keeps that to Apple silicon, the only kind of Mac that builds Topset.
build_destination="generic/platform=iOS Simulator"

# One set of settings for the tests and the app build. Xcode builds remote
# packages with warnings suppressed, a flag the Swift driver refuses next to
# warnings-as-errors; turning suppression off lets both apply, so Apple's
# runtime packages must build warning-free too. Compilation caching stays
# off: writing every compiler output to its store costs time, and CI saw no
# faster compiles from restoring it. The index store only serves Xcode's editor, so
# command-line builds skip it. Each build ends with Xcode's timing summary:
# the time spent in each kind of build step, so CI logs show where it goes.
#
# Explicitly built modules stay off: the driver's dependency scan before
# every module cost more than it saved (a clean build on a Mac took 99 s
# with them, 68 s without).
settings=(
  ARCHS=arm64
  CODE_SIGNING_ALLOWED=NO
  SWIFT_TREAT_WARNINGS_AS_ERRORS=NO SWIFT_SUPPRESS_WARNINGS=NO
  COMPILATION_CACHE_ENABLE_CACHING=NO
  COMPILER_INDEX_STORE_ENABLE=NO
  SWIFT_ENABLE_EXPLICIT_MODULES=NO
  # Warnings are errors, set here rather than by SWIFT_TREAT_WARNINGS_AS_ERRORS
  # because the compiler takes the last of these flags and Xcode puts that
  # setting's flag after these.
  OTHER_SWIFT_FLAGS='$(inherited) -warnings-as-errors'
)
# CI always builds from clean, so there it compiles each module whole: a
# third of the compiler time of file-by-file builds, which only pay off when
# a later build recompiles just the files that changed, as on a Mac.
if [[ -n "${CI:-}" ]]; then
  settings+=(SWIFT_COMPILATION_MODE=wholemodule)
fi

# Boots the simulator unless it is already up. xcodebuild leaves a simulator
# it did not boot itself running, so the screenshots find it ready.
boot() {
  xcrun simctl boot "$simulator_id" 2>/dev/null || true
  xcrun simctl bootstatus "$simulator_id" -b >/dev/null
}

# Runs one xcodebuild compile and shows only what a reader needs: errors,
# warnings and, at the end, Xcode's build timing summary (the time spent in
# each kind of build step), which -quiet would hide, then when each module's
# compile started, because a module that many others wait for holds up the
# whole build. The whole log stays in build/<name>.log.
compile() {
  local name=$1
  shift
  mkdir -p "$PWD/build"
  xcodebuild "$@" -showBuildTimingSummary 2>&1 | tee "$PWD/build/$name.log" | python3 -c '
import re, sys, time
start, summary, modules = time.time(), False, {}
shown = re.compile(r": (error|warning): |\*\* [A-Z -]+ FAILED \*\*")
for line in sys.stdin:
    summary = summary or "Build Timing Summary" in line
    if summary or shown.search(line):
        print(line, end="", flush=True)
    step = re.match(r"(Swift\w+|CompileAssetCatalog\w*|Ld) .*\(in target .(\w+).", line)
    if step:
        modules.setdefault(step.groups(), int(time.time() - start))
print("ios: seconds into the build when each step was first reported:")
for (step, target), seconds in sorted(modules.items(), key=lambda item: item[1]):
    print(f"  {seconds:5}  {step}  {target}")
'
}

# Siri, Shortcuts and the controls only see intents that Xcode wrote into the
# app's and the widget extension's metadata, and a build that drops one from
# the package still passes. This fails it instead.
check_intents() {
  python3 - "$derived_data/Build/Products/Debug-iphonesimulator/Topset.app" <<'PY'
import json, sys
app = sys.argv[1]
shared = {"StartWorkoutIntent", "LogSetIntent", "LogNextSetIntent"}
wanted = {app: shared | {"StartRestIntent", "SkipRestIntent"}, f"{app}/PlugIns/TopsetWidgets.appex": shared}
failed = False
for bundle, intents in wanted.items():
    with open(f"{bundle}/Metadata.appintents/extract.actionsdata") as file:
        metadata = json.load(file)
    actions = metadata.get("actions", {})
    missing = sorted(intents - set(actions))
    phrases = len(metadata.get("autoShortcuts", []))
    print(f"ios: {bundle.rsplit('/', 1)[1]} lists {len(actions)} intents and {phrases} Siri shortcuts")
    if missing or (bundle == app and phrases != 4):
        print(f"ios: missing intents: {missing or 'none'}; the app needs 4 Siri shortcuts")
        print(f"ios: its metadata holds {sorted(metadata)} and the intents {sorted(actions)}")
        failed = True
sys.exit(1 if failed else 0)
PY
}

# Builds the app and its extensions, without the tests.
build_app() {
  compile build build \
    "${workspace[@]}" \
    -destination "$build_destination" -derivedDataPath "$derived_data" \
    -IDEBuildingContinueBuildingAfterErrors=YES \
    "${settings[@]}"
  echo "ios: app built in ${SECONDS}s"
  check_intents
}

# Builds the app and TopsetUITests, then runs the UI test classes named (one
# or more, space-separated) on the booted simulator into
# build/<name>.xcresult, and copies what the tests attached (screenshots,
# measurements) to build/<name>.
ui_tests() {
  local classes=$1 name=$2 class only=()
  for class in $classes; do only+=(-only-testing:"TopsetUITests/$class"); done
  local results="$PWD/build/$name.xcresult" out="$PWD/build/$name"
  rm -rf "$results" "$out"
  xcodebuild build-for-testing -quiet -showBuildTimingSummary \
    -project Topset.xcodeproj -scheme TopsetUITests \
    -destination "$build_destination" -derivedDataPath "$derived_data" \
    "${settings[@]}" || return 65
  echo "ios: app and UI tests built, ${SECONDS}s in"
  if [[ "$name" == month || "$name" == lifters || "$name" == night ]]; then
    # Their server is plain HTTP on this Mac, which iOS refuses by default.
    plutil -replace NSAppTransportSecurity -json '{"NSAllowsLocalNetworking":true,"NSAllowsArbitraryLoads":true}' \
      "$derived_data/Build/Products/Debug-iphonesimulator/Topset.app/Info.plist"
  fi
  find_simulator
  boot
  status=0
  # PERF_BUDGETS reaches the tests as an environment variable: xcodebuild
  # passes TEST_RUNNER_-prefixed variables to the test runner without it.
  TEST_RUNNER_PERF_BUDGETS="$(cd ../.. && pwd)/perf-budgets.json" \
    xcodebuild test-without-building -quiet \
    -project Topset.xcodeproj -scheme TopsetUITests \
    -destination "$destination" -derivedDataPath "$derived_data" \
    -resultBundlePath "$results" "${only[@]}" \
    "${settings[@]}" || status=65
  mkdir -p "$out"
  xcrun xcresulttool export attachments --path "$results" --output-path "$out" >/dev/null || true
  if [[ $status -ne 0 ]]; then
    xcrun xcresulttool get test-results summary --path "$results" --compact || true
  fi
  return $status
}

# In CI, print every sweep screenshot, shrunk to a JPEG, as base64 between
# "ios: shot-begin/-end <name>" lines, and every screen's audit between
# "ios: audit-begin/-end <name>" lines, so the whole sweep can be read from
# the job log (`pnpm ios:shots`) where the uploaded artifact is unreachable.
# Only the sweep's own attachments, "<screen>-<light|dark>-<default|largest>"
# and that name plus "-audit", are printed; XCTest's own ones are not.
print_sweep() {
  [[ -n "${CI:-}" && -f build/sweep/manifest.json ]] || return 0
  local small file name
  small=$(mktemp -d)
  jq -r '.[].attachments[] | [.exportedFileName, .suggestedHumanReadableName] | @tsv' build/sweep/manifest.json |
    while IFS=$'\t' read -r file name; do
      name=$(sed -E 's/\.[A-Za-z]+$//; s/_[0-9]+_[0-9A-Fa-f-]{36}$//' <<<"$name")
      if [[ "$name" =~ ^[a-z0-9_-]+-(light|dark)-(default|largest)-audit$ ]]; then
        echo "ios: audit-begin ${name%-audit}"
        cat "build/sweep/$file"
        echo
        echo "ios: audit-end ${name%-audit}"
      elif [[ "$name" =~ ^[a-z0-9_-]+-(light|dark)-(default|largest)$ ]] &&
        sips -s format jpeg -s formatOptions 55 -Z 1100 "build/sweep/$file" --out "$small/$name.jpg" >/dev/null; then
        echo "ios: shot-begin $name"
        base64 -b 76 -i "$small/$name.jpg"
        echo "ios: shot-end $name"
      fi
    done
  rm -rf "$small"
}

# In CI, print every FlowTourTests stop ("tour__<start>__<step>") as a
# shrunk JPEG in base64 between "ios: shot-begin/-end <name>" lines, and its
# words and controls between "ios: words-begin/-end <name>" lines, so the
# design canvas can be rebuilt from the job log.
print_flows() {
  [[ -n "${CI:-}" && -f build/flows/manifest.json ]] || return 0
  local small file name
  small=$(mktemp -d)
  jq -r '.[].attachments[] | [.exportedFileName, .suggestedHumanReadableName] | @tsv' build/flows/manifest.json |
    while IFS=$'\t' read -r file name; do
      name=$(sed -E 's/\.[A-Za-z]+$//; s/_[0-9]+_[0-9A-Fa-f-]{36}$//' <<<"$name")
      [[ "$name" == tour__* ]] || continue
      name=${name#tour__}
      if [[ "$name" == *__words ]]; then
        echo "ios: words-begin ${name%__words}"
        cat "build/flows/$file"
        echo
        echo "ios: words-end ${name%__words}"
      elif sips -s format jpeg -s formatOptions 50 -Z 1200 "build/flows/$file" --out "$small/shot.jpg" >/dev/null; then
        echo "ios: shot-begin $name"
        base64 -b 76 -i "$small/shot.jpg"
        echo "ios: shot-end $name"
      fi
    done
  rm -rf "$small"
}

# Builds the library that moves the app's clock: loaded into the simulator's
# copy of Topset alone, it adds the seconds in the file named by MONTH_CLOCK to
# every way of asking what time it is. A call made while answering one is left
# alone, so nothing is moved twice. While the file named by MONTH_FULL exists,
# the app can write to no file, as on a phone with no space left.
build_clock() {
  xcrun --sdk iphonesimulator clang -dynamiclib -O2 -target arm64-apple-ios26.0-simulator \
    -framework CoreFoundation -x c - -o "$1" <<'C'
#include <CoreFoundation/CoreFoundation.h>
#include <fcntl.h>
#include <math.h>
#include <pthread.h>
#include <signal.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <sys/resource.h>
#include <sys/time.h>
#include <time.h>
#include <unistd.h>

static const volatile double *seconds;
static __thread int depth;

__attribute__((constructor)) static void open_clock(void) {
  const char *path = getenv("MONTH_CLOCK");
  int file = path ? open(path, O_RDONLY) : -1;
  if (file < 0) return;
  void *held = mmap(NULL, sizeof(double), PROT_READ, MAP_SHARED, file, 0);
  if (held != MAP_FAILED) seconds = held;
  close(file);
}

static void *watch_space(void *path) {
  struct rlimit before;
  getrlimit(RLIMIT_FSIZE, &before);
  for (int was = 0;; usleep(100000)) {
    int full = access(path, F_OK) == 0;
    if (full == was) continue;
    struct rlimit none = {0, before.rlim_max};
    setrlimit(RLIMIT_FSIZE, full ? &none : &before);
    was = full;
  }
  return NULL;
}

__attribute__((constructor)) static void open_space(void) {
  char *path = getenv("MONTH_FULL");
  pthread_t thread;
  if (!path) return;
  // Going over the limit then fails the write in place of ending the app.
  signal(SIGXFSZ, SIG_IGN);
  pthread_create(&thread, NULL, watch_space, path);
}

static double ahead(void) { return depth == 0 && seconds ? floor(*seconds) : 0; }

static int moved_gettimeofday(struct timeval *now, void *zone) {
  double add = ahead();
  depth++;
  int result = gettimeofday(now, zone);
  depth--;
  if (now) now->tv_sec += (long)add;
  return result;
}

static int moved_clock_gettime(clockid_t clock, struct timespec *now) {
  double add = clock == CLOCK_REALTIME ? ahead() : 0;
  depth++;
  int result = clock_gettime(clock, now);
  depth--;
  if (now) now->tv_sec += (long)add;
  return result;
}

static time_t moved_time(time_t *out) {
  double add = ahead();
  depth++;
  time_t now = time(NULL) + (time_t)add;
  depth--;
  if (out) *out = now;
  return now;
}

static CFAbsoluteTime moved_absolute(void) {
  double add = ahead();
  depth++;
  CFAbsoluteTime now = CFAbsoluteTimeGetCurrent() + add;
  depth--;
  return now;
}

#define MOVE(name, to) \
  __attribute__((used, section("__DATA,__interpose"))) static const struct { const void *with, *what; } \
  of_##name = {(const void *)to, (const void *)name};
MOVE(gettimeofday, moved_gettimeofday)
MOVE(clock_gettime, moved_clock_gettime)
MOVE(time, moved_time)
MOVE(CFAbsoluteTimeGetCurrent, moved_absolute)
C
}

# In CI, print the month's pictures, each with its words, then its logs.
print_month() {
  [[ -n "${CI:-}" ]] || return 0
  # The API server leaves the log so that a full pipe refuses a write instead of waiting, which cut the
  # pictures off at the first one.
  python3 -c 'import os; os.set_blocking(1, True); os.set_blocking(2, True)'
  local file name
  for name in month.log server.log; do
    echo "ios: log-begin $name"
    cat "$1/$name" 2>/dev/null || true
    echo "ios: log-end $name"
  done
  for file in "$1"/shots/*.jpg; do
    [[ -e "$file" ]] || continue
    name=$(basename "$file" .jpg)
    echo "ios: shot-begin $name"
    base64 -b 76 -i "$file"
    echo "ios: shot-end $name"
    echo "ios: words-begin $name"
    cat "${file%.jpg}.txt" 2>/dev/null || true
    echo
    echo "ios: words-end $name"
  done
  for file in "$1"/sample-*.txt; do
    [[ -e "$file" ]] || continue
    echo "ios: sample-begin $(basename "$file" .txt)"
    gzip -c "$file" | base64 -b 76
    echo "ios: sample-end"
  done
  grep -E '"level":"(warn|error)"' "$1/api.log" 2>/dev/null | tail -100 || true
  # A build that failed never started a simulator.
  [[ -n "${simulator_id:-}" ]] || return 0
  echo "ios: log-begin app.log"
  xcrun simctl spawn "$simulator_id" log show --style compact --info --last 6h \
    --predicate 'subsystem == "app.topset.Topset"' | tail -4000 || true
  echo "ios: log-end app.log"
}

# While a test plays, notes what Topset is busy with for half a minute each time
# the test writes a name to $1/sampling. A simulator's app is an ordinary Mac
# process, so `sample` names the lines a frozen screen waited for.
note_work() {
  local name
  while sleep 0.3; do
    [[ -e "$1/sampling" ]] || continue
    name=$(cat "$1/sampling")
    rm -f "$1/sampling"
    sample Topset 30 2 -mayDie -file "$1/sample-$name.txt" >"$1/noting" 2>&1 \
      || echo "no notes for $name: $(tail -1 "$1/noting")" >>"$1/month.log"
  done
}

# The same for the openings: half a minute a millisecond at a time, ending when the next one begins.
note_openings() {
  local name
  while sleep 0.2; do
    [[ -e "$1/sampling" ]] || continue
    name=$(cat "$1/sampling")
    sample Topset 25 1 -mayDie -file "$1/$name.txt" >/dev/null 2>&1 &
    sleep 1
    rm -f "$1/sampling"
    wait $! || true
  done
}

# Launches the app the tests left behind five times with nothing driving it, then leaves it and comes back three times,
# noting what it is busy with.
note_launches() {
  local run
  xcrun simctl terminate "$simulator_id" app.topset.Topset 2>/dev/null || true
  xcrun simctl launch "$simulator_id" app.topset.Topset -TopsetFresh YES -TopsetSeed year >/dev/null
  sleep 25
  for run in 1 2 3 4 5; do
    xcrun simctl terminate "$simulator_id" app.topset.Topset 2>/dev/null || true
    sleep 2
    sample Topset 4 1 -wait -mayDie -file "$1/launch-$run.txt" >/dev/null 2>&1 &
    sleep 1
    xcrun simctl launch "$simulator_id" app.topset.Topset >/dev/null
    wait $! || true
  done
  sample Topset 12 1 -mayDie -file "$1/return.txt" >/dev/null 2>&1 &
  for run in 1 2 3; do
    xcrun simctl launch "$simulator_id" com.apple.Preferences >/dev/null
    sleep 1.5
    xcrun simctl launch "$simulator_id" app.topset.Topset >/dev/null
    sleep 2
  done
  wait $! || true
}

# Plays a UI test class ($1) against the real API on this machine, on a clock the
# test turns, into build/$2. $3 is what the run's page says when all went well.
live_tests() {
  local folder="$PWD/build/$2-live" server notes status=0
  rm -rf "$folder"
  mkdir -p "$folder/shots"
  # Eight zero bytes: no seconds ahead.
  head -c 8 /dev/zero >"$folder/clock"
  echo good >"$folder/signal"
  : >"$folder/month.log"
  build_clock "$folder/clock.dylib"
  MONTH_FOLDER="$folder" node ../api/test/liveMonthServer.ts &
  server=$!
  note_work "$folder" &
  notes=$!
  # Or bash writes that it ended into the middle of a picture.
  disown "$notes"
  export TEST_RUNNER_MONTH_FOLDER="$folder" TEST_RUNNER_MONTH_CLOCK_LIBRARY="$folder/clock.dylib"
  ui_tests "$1" "$2" || status=$?
  kill "$server" "$notes" 2>/dev/null || true
  # Two runs lost everything after the first picture to "base64: write error": some tool above can leave this
  # output non-blocking, and then a write fails as soon as the log falls behind. A picture that can't be printed
  # never costs the rest.
  python3 -c 'import os; os.set_blocking(1, True); os.set_blocking(2, True)'
  print_month "$folder" || true
  # The run's page on GitHub opens with what went wrong, in plain words.
  if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    sed -n 's/^.*CHECK /- /p' "$folder/month.log" >>"$GITHUB_STEP_SUMMARY"
    if grep -q '^PROBLEM' "$folder/month.log"; then
      sed -n 's/^PROBLEM /- /p' "$folder/month.log" >>"$GITHUB_STEP_SUMMARY"
    elif [[ $status -eq 0 ]]; then
      echo "$3" >>"$GITHUB_STEP_SUMMARY"
    else
      echo "It never got going. The log says why." >>"$GITHUB_STEP_SUMMARY"
    fi
  fi
  return $status
}

# In CI, print each MenuPlacementTests screenshot ("<screen>-menu", the
# question it opens, or what was missing) as a shrunk JPEG in base64 between
# "ios: shot-begin/-end <name>" lines, so the menus can be checked from the
# job log.
print_menus() {
  [[ -n "${CI:-}" && -f build/journey/manifest.json ]] || return 0
  local small file name
  small=$(mktemp -d)
  jq -r '.[].attachments[] | [.exportedFileName, .suggestedHumanReadableName] | @tsv' build/journey/manifest.json |
    while IFS=$'\t' read -r file name; do
      name=$(sed -E 's/\.[A-Za-z]+$//; s/_[0-9]+_[0-9A-Fa-f-]{36}$//' <<<"$name")
      if [[ "$name" =~ -(menu|delete|remove|missing|no-menu)$ ]] &&
        sips -s format jpeg -s formatOptions 55 -Z 1100 "build/journey/$file" --out "$small/$name.jpg" >/dev/null; then
        echo "ios: shot-begin $name"
        base64 -b 76 -i "$small/$name.jpg"
        echo "ios: shot-end $name"
      fi
    done
  rm -rf "$small"
}

# Saves a screenshot once the app has drawn its screen. Until then the shot is
# black under the status bar and compresses to about 75 KB; a drawn
# screen is well over 120 KB. Fails after ten minutes without one.
photograph_when_drawn() {
  local file=$1 waited=0
  while true; do
    sleep 5
    waited=$((waited + 5))
    # A simulator still starting up can refuse one; the next try gets it.
    if xcrun simctl io "$simulator_id" screenshot --type=png "$file" >/dev/null 2>&1 &&
      (($(wc -c <"$file") > 120000)); then
      break
    fi
    if ((waited >= 600)); then
      echo "ios: $(basename "$file") was still blank after $waited s" >&2
      return 1
    fi
  done
  # Charts and drawings settle after the first frame.
  sleep 5
  xcrun simctl io "$simulator_id" screenshot --type=png "$file" >/dev/null 2>&1
  echo "ios: $(basename "$file") drawn within $waited s"
}

# In CI, print the App Store and iPad screenshots between "ios: shot-begin/-end
# <folder>-<name>" lines, so they can be read from the job log without
# downloading the artifact: the App Store ones as the full PNG, ready to
# upload; the iPad ones as shrunk JPEGs.
print_screenshots() {
  [[ -n "${CI:-}" ]] || return 0
  local small file name
  small=$(mktemp -d)
  for file in "$out"/app-store/*.png "$out"/ipad/*.png; do
    [[ -e "$file" ]] || continue
    name="$(basename "$(dirname "$file")")-$(basename "$file" .png)"
    echo "ios: shot-begin $name"
    if [[ "$file" == */app-store/* ]]; then
      base64 -b 76 -i "$file"
    elif sips -s format jpeg -s formatOptions 55 -Z 1100 "$file" --out "$small/$name.jpg" >/dev/null; then
      base64 -b 76 -i "$small/$name.jpg"
    fi
    echo "ios: shot-end $name"
  done
  rm -rf "$small"
}

# A component image the baseline tests just recorded, or a render that
# differed from its baseline, exists only on the machine that ran them. In
# CI, print each as base64 between markers, so it can be copied out of the
# job log, reviewed and committed.
print_new_baselines() {
  [[ -n "${CI:-}" ]] || return 0
  cd "$(git rev-parse --show-toplevel)/apps/ios"
  git ls-files --others --exclude-standard -- 'Packages/TopsetKit/Tests/*/Baselines/*.png' |
    cat - <(find Packages/TopsetKit/Tests -path '*/Baselines/*.actual.png') | sort -u |
    while read -r file; do
      echo "ios: baseline-begin $file"
      base64 <"$file"
      echo "ios: baseline-end $file"
    done
}

# Runs one test target in a process of its own on $simulator_id's iOS, which
# never boots: no Home Screen, daemons or widgets start, so the tests have the
# Mac to themselves. On CI, Store's tests took 2 to 3 minutes this way against
# 4 to 9 on a booted simulator, whose boot took another 3 to 5. What needs those
# daemons doesn't work here: a key window, iOS's list of file types, the GPU
# (component images are drawn by the CPU). The log stays in build/tests, and
# <target>.failed beside it marks a failure. A run that tested nothing
# fails too.
run_target() {
  local target=$1 log="$PWD/build/tests/$1.log" from=$SECONDS status=0
  perl -e 'alarm 900; exec @ARGV' xcrun simctl spawn --standalone "$simulator_id" \
    "$DEVELOPER_DIR/Platforms/iPhoneSimulator.platform/Developer/Library/Xcode/Agents/xctest" \
    -XCTest All "$products/$target.xctest" >"$log" 2>&1 || status=$?
  if [[ $status -ne 0 ]] || ! grep -qE 'Test run with [1-9][0-9]* test' "$log"; then
    touch "$PWD/build/tests/$target.failed"
    echo "ios: $target failed after $((SECONDS - from))s (exit $status)"
  else
    echo "ios: $target passed in $((SECONDS - from))s"
  fi
}

# Whether every issue in a target's log is a speed test's ("own_week took
# 0.0085 seconds, budget 8 ms"), in a run that reached its end.
only_over_budget() {
  local issues slow
  issues=$(grep -c ' recorded an issue' "$1" || true)
  slow=$(grep -cE 'budget [0-9.]+ ms$' "$1" || true)
  [[ $issues -gt 0 && $issues -eq $slow ]] && grep -q 'Test run with' "$1"
}

# Runs the test targets ONLY_TESTING names, or all of them, two at a time: one
# more made Store's slower and saved nothing. The longest start first, so
# the short ones fill the other place.
run_tests() {
  export simulator_id products="$derived_data/Build/Products/Debug-iphonesimulator"
  export DEVELOPER_DIR="${DEVELOPER_DIR:-$(xcode-select -p)}"
  local platform="$DEVELOPER_DIR/Platforms/iPhoneSimulator.platform/Developer"
  export SIMCTL_CHILD_DYLD_FRAMEWORK_PATH="$products:$products/PackageFrameworks:$platform/Library/Frameworks"
  export SIMCTL_CHILD_DYLD_LIBRARY_PATH="$products:$platform/usr/lib"
  export -f run_target
  rm -rf build/tests
  mkdir -p build/tests
  local targets longest="StoreTests DesignSystemTests HomeTests AppFeatureTests"
  if [[ "${ONLY_TESTING:-all}" == all ]]; then
    targets=$(find "$products" -maxdepth 1 -name '*.xctest' -exec basename {} .xctest \; | sort)
  else
    targets=$(tr ' ' '\n' <<<"$ONLY_TESTING" | sed '/^$/d')
  fi
  {
    for target in $longest; do grep -x "$target" <<<"$targets" || true; done
    grep -vxE "${longest// /|}" <<<"$targets" || true
  } | xargs -P 2 -I{} bash -c 'run_target {}'
  # A speed test that ran over its budget beside another target gets one more
  # go with the Mac to itself; code that is slow fails that too.
  local failed target log
  for failed in build/tests/*.failed; do
    [[ -e "$failed" ]] || break
    target=$(basename "$failed" .failed)
    log="build/tests/$target.log"
    if only_over_budget "$log"; then
      echo "ios: $target only ran over a time budget, so it runs again alone:"
      grep -E 'budget [0-9.]+ ms$' "$log"
      rm "$failed"
      run_target "$target"
    fi
  done
  ! compgen -G 'build/tests/*.failed' >/dev/null
}

# Prints why each failed target failed, then how long each target's tests ran
# and the slowest, because the tests take a third of the CI job.
report_tests() {
  python3 - build/tests <<'PY'
import pathlib, re, sys
folder = pathlib.Path(sys.argv[1])
seconds, cases = {}, []
ended = re.compile(r"^\S+ Test (?!run with|case )(.+?)(?: with \d+ test cases?)? (?:passed|failed) after ([\d.]+) seconds")
for log in sorted(folder.glob("*.log")):
    lines = log.read_text(errors="replace").splitlines()
    running = set()
    for line in lines:
        if started := re.match(r"^\S+ Test (?!run |case )(.+) started\.$", line):
            running.add(started[1])
        if done := ended.match(line):
            running.discard(done[1])
            cases.append((float(done[2]), log.stem, done[1]))
        if whole := re.search(r"Test run with .* after ([\d.]+) seconds", line):
            seconds[log.stem] = float(whole[1])
    if not log.with_suffix(".failed").exists():
        continue
    print(f"ios: why {log.stem} failed:")
    # Core Data says the same line for every store when no daemon answers it.
    told = [line for line in lines if not line.startswith("CoreData: error: unable to check registration")]
    reasons = [line for line in told if re.search(r"^[^\w\s]+ .*(recorded an issue|failed after)|↳|[Ff]atal error|signal \d", line)]
    print("\n".join(f"  {line}" for line in (reasons or told[-40:])[:200]))
    if running:
        print(f"  still running when it ended: {', '.join(sorted(running))}")
print("ios: seconds of tests in each target:")
for target, took in sorted(seconds.items(), key=lambda item: -item[1]):
    print(f"  {took:7.1f}  {target}")
print("ios: slowest tests:")
for took, target, name in sorted(cases, reverse=True)[:25]:
    print(f"  {took:7.1f}  {target}  {name}")
PY
}

case "${1:-}" in
  build)
    build_app
    ;;
  test)
    # Pull requests run only the test targets their change can reach
    # (scripts/swiftTests.ts); main and local runs take every one. The build
    # compiles every test either way: -only-testing does not narrow it.
    case "${ONLY_TESTING:-all}" in
      all) ;;
      none)
        echo "ios: no TopsetKit test target can see this change; building the app alone."
        build_app
        exit 0
        ;;
      *)
        echo "ios: testing only $ONLY_TESTING"
        ;;
    esac
    # The simulated edge-case lifters' recorded year, from the TypeScript on
    # this commit, for TrainingTests to replay through the Swift port.
    node ../../packages/training/test/writeSimLifters.ts build/sim-lifters.json
    # One build-for-testing compiles the app, its extensions and every test,
    # for any simulator, and only then do the tests run.
    # Code coverage stays off: nothing reads it, and it instruments every
    # module and makes each test process write its counters on exit.
    compile build-for-testing build-for-testing \
      "${workspace[@]}" \
      -destination "$build_destination" -derivedDataPath "$derived_data" \
      -enableCodeCoverage NO \
      -IDEBuildingContinueBuildingAfterErrors=YES \
      "${settings[@]}"
    echo "ios: app and tests compiled, ${SECONDS}s in"
    # Judged at the end, so a missing intent doesn't hide what the tests say.
    intents=0
    check_intents || intents=65
    find_simulator
    failed=0
    run_tests || failed=65
    print_new_baselines
    report_tests
    [[ $failed -eq 0 ]] || exit $failed
    echo "ios: tests passed, ${SECONDS}s in"
    exit $intents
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
    # A phone with one display: simctl refuses to screenshot an iPhone Duo
    # without being told which of its two to use.
    find_simulator "${SIMULATOR:-iphone \\d+ pro\$}"
    boot
    # A fixed status bar, so screenshots differ only when the app does.
    xcrun simctl status_bar "$simulator_id" override --time 9:41 \
      --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
    # Debug builds open the screen named by -TopsetScreen (Store/ScreenTour).
    # Sign-in screens need an empty phone; the rest use the week3 lifter.
    # The workout goes last, because a running workout reopens on launch.
    signed_out=(welcome signin-email signin-code)
    seeded=(
      about-you health gym import connect
      home home-short programs programs-program review programs-build programs-ask programs-coach programs-find reports
      changelog history history-calendar history-day exercise
      you settings-profile settings-gym settings-training settings-connections
      settings-health settings-notifications settings-appearance settings-data
      settings-account settings-feedback settings-about
      workout workout-keypad workout-taken
    )
    shoot() {
      local name=$1 appearance=$2
      shift 2
      xcrun simctl terminate "$simulator_id" app.topset.Topset 2>/dev/null || true
      xcrun simctl launch "$simulator_id" app.topset.Topset "$@" >/dev/null
      sleep 4
      xcrun simctl io "$simulator_id" screenshot --type=png "$out/$name-$appearance.png" >/dev/null
    }
    for appearance in light dark; do
      xcrun simctl ui "$simulator_id" appearance "$appearance"
      xcrun simctl uninstall "$simulator_id" app.topset.Topset 2>/dev/null || true
      xcrun simctl install "$simulator_id" "$app"
      for name in "${signed_out[@]}"; do
        if [[ "$name" == welcome ]]; then shoot "$name" "$appearance"; else
          shoot "$name" "$appearance" -TopsetScreen "$name"
        fi
      done
      for name in "${seeded[@]}"; do
        shoot "$name" "$appearance" -TopsetSeed week3 -TopsetScreen "$name"
      done
    done
    # The main screens on an iPad, where an iPhone-only app still installs and
    # App Review often tests it. Skipped with a note when this Xcode has no
    # such simulator.
    ipad=(
      welcome about-you health connect home programs programs-program review
      history history-day exercise you settings-connections workout workout-keypad
    )
    extra_pass() {
      local folder=$1 pattern=$2 appearance=$3
      shift 3
      if ! (find_simulator "$pattern" >/dev/null 2>&1); then
        echo "ios: note: no simulator like \"$pattern\"; skipping $folder screenshots."
        return 0
      fi
      xcrun simctl shutdown "$simulator_id" 2>/dev/null || true
      find_simulator "$pattern"
      boot
      xcrun simctl status_bar "$simulator_id" override --time 9:41 \
        --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
      xcrun simctl ui "$simulator_id" appearance "$appearance"
      xcrun simctl uninstall "$simulator_id" app.topset.Topset 2>/dev/null || true
      xcrun simctl install "$simulator_id" "$app"
      mkdir -p "$out/$folder"
      local index=1 name
      for name in "$@"; do
        if [[ "$name" == welcome ]]; then
          shoot "$folder/$index-$name" "$appearance"
        else
          # From an empty phone each time, so a workout one screen opened
          # doesn't reopen over the next.
          shoot "$folder/$index-$name" "$appearance" -TopsetFresh YES -TopsetSeed week3 -TopsetScreen "$name"
        fi
        index=$((index + 1))
      done
    }
    extra_pass ipad "ipad" light "${ipad[@]}"
    # A screen that crashed shows the Home Screen instead; print why.
    for report in "$HOME"/Library/Logs/DiagnosticReports/Topset*.ips; do
      [[ -e "$report" ]] || continue
      echo "ios: Topset crashed during screenshots: $report"
      # The report is a header line then JSON; print the crashed thread's frames.
      python3 - "$report" <<'PY'
import json, sys
text = open(sys.argv[1]).read()
body = json.loads(text[text.index("\n") + 1:])
images = body.get("usedImages", [])
print(body.get("exception"), body.get("asi", ""))
thread = body["threads"][body.get("faultingThread", 0)]
for frame in thread.get("frames", [])[:40]:
    image = images[frame["imageIndex"]].get("name", "?") if frame.get("imageIndex", -1) < len(images) else "?"
    where = f'{frame.get("sourceFile", "")}:{frame.get("sourceLine", "")}' if frame.get("sourceFile") else ""
    print(f'  {image}  {frame.get("symbol", hex(frame.get("imageOffset", 0)))}  {where}')
PY
    done
    # The order the screens were taken in, for the pull request comment.
    printf '%s\n' "${signed_out[@]}" "${seeded[@]}" >"$out/order.txt"
    echo "ios: $(find "$out" -name '*.png' | wc -l | tr -d ' ') screenshots in $out"
    print_screenshots || echo "ios: could not print the screenshots into the log"
    ;;
  store)
    app="$derived_data/Build/Products/Debug-iphonesimulator/Topset.app"
    if [[ ! -d "$app" ]]; then
      echo "ios: no app at $app; run scripts/xcode.sh build first." >&2
      exit 1
    fi
    out="$PWD/build/screenshots"
    rm -rf "$out/app-store"
    mkdir -p "$out/app-store"
    find_simulator 'iphone \d+ pro$'
    boot
    xcrun simctl status_bar "$simulator_id" override --time 9:41 \
      --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
    xcrun simctl ui "$simulator_id" appearance dark
    xcrun simctl uninstall "$simulator_id" app.topset.Topset 2>/dev/null || true
    xcrun simctl install "$simulator_id" "$app"
    # The order they are uploaded in: logging first, the AI's draft last.
    # Logging 13 weeks of workouts takes a debug build a while, so a lifter is
    # seeded once and kept for every screen after the first.
    index=1
    seeded=""
    for shot in store-workout:workout store:home store:exercise store:history store:review; do
      screen=${shot#*:}
      seed=${shot%%:*}
      arguments=(-TopsetScreen "$screen")
      if [[ "$seed" != "$seeded" ]]; then
        arguments+=(-TopsetFresh YES -TopsetSeed "$seed")
        seeded=$seed
      fi
      xcrun simctl terminate "$simulator_id" app.topset.Topset 2>/dev/null || true
      xcrun simctl launch "$simulator_id" app.topset.Topset "${arguments[@]}" >/dev/null
      photograph_when_drawn "$out/app-store/$index-$screen.png"
      index=$((index + 1))
    done
    print_screenshots || echo "ios: could not print the screenshots into the log"
    ;;
  sweep)
    started=$(date '+%Y-%m-%d %H:%M:%S')
    status=0
    ui_tests ScreenSweepTests sweep || status=$?
    [[ -n "${simulator_id:-}" ]] || exit $status
    print_sweep || echo "ios: could not print the sweep into the log"
    # SwiftUI reports misuse (state changed during an update, and the like)
    # as faults in the app's own log; Topset logs its own failures as errors.
    # Left out: XCTest's own lines, and what an unsigned simulator build
    # always logs (no App Group, HealthKit entitlement or haptics library).
    warnings=$(xcrun simctl spawn "$simulator_id" log show --style compact --start "$started" \
      --predicate 'process == "Topset" AND (messageType == error OR messageType == fault)
        AND NOT subsystem IN {"com.apple.dt.xctest", "com.apple.containermanager", "com.apple.HealthKit"}
        AND NOT eventMessage CONTAINS "entitlement" AND NOT eventMessage CONTAINS "hapticpatternlibrary"' |
      grep 'Topset\[' || true)
    if [[ -n "$warnings" ]]; then
      echo "ios: the app logged $(wc -l <<<"$warnings" | tr -d ' ') runtime warnings or errors:"
      # The log can hold bytes that are not UTF-8, which BSD sort and sed
      # refuse in a UTF-8 locale; head closing the pipe early is fine too.
      { LC_ALL=C sed -E 's/^[^ ]+ [^ ]+ +[A-Za-z]+ +//' <<<"$warnings" | LC_ALL=C sort -u | head -100; } || true
      status=65
    fi
    echo "ios: $(find build/sweep -name '*.png' | wc -l | tr -d ' ') screenshots in build/sweep"
    exit $status
    ;;
  journey)
    status=0
    tests="FirstWeekJourneyTests MenuPlacementTests TodayStartTests HistorySearchTests FindProgramTests FriendPagesTests LiveWorkoutJourneyTests"
    if (($# > 1)); then tests="${*:2}"; fi
    ui_tests "$tests" journey || status=$?
    print_menus || echo "ios: could not print the menu screenshots into the log"
    exit $status
    ;;
  month)
    live_tests LiveMonthTests month "Four weeks played and nothing went wrong."
    ;;
  lifters)
    live_tests LifterChecksTests lifters "Every check passed."
    ;;
  night)
    live_tests NightLiftersTests night "Every lifter got through."
    ;;
  flows)
    # Seven shards, so CI can run them side by side: FlowTourTests' tests
    # split by how many screens each opens.
    case "${2:-all}" in
      1) tests="FlowTourTests/testSignedOut FlowTourTests/testSetup FlowTourTests/testToday FlowTourTests/testWorkoutFlow FlowTourTests/testWorkoutFlowDark FlowTourTests/testWorkout TodayStartTests" ;;
      2) tests="FindProgramTests FlowTourTests/testHistory FlowTourTests/testPrograms" ;;
      3) tests="FlowTourTests/testYou FlowTourTests/testStates" ;;
      4) tests="HistorySearchTests FlowTourTests/testDeep FlowTourTests/testLooks" ;;
      5) tests="FlowTourTests/testFriends FlowTourTests/testFriendsWorkoutFlow FlowTourTests/testFriendsWalkFlow FlowTourTests/testDark" ;;
      6) tests="FlowTourTests/testLargestText" ;;
      7) tests="FlowTourTests/testGuide" ;;
      # On an iPhone Duo's open display: CI picks it with $SIMULATOR.
      duo) tests="FlowTourTests/testWide" ;;
      *) tests="FlowTourTests" ;;
    esac
    status=0
    ui_tests "$tests" flows || status=$?
    print_flows || echo "ios: could not print the flows into the log"
    exit $status
    ;;
  perf)
    status=0
    ui_tests PerfTests perf || status=$?
    # Each measurement is attached as text: "cold_launch: median 312.5 of [...]".
    find build/perf -name '*.txt' -exec cat {} \; -exec echo \; | sed 's/^/ios: /'
    exit $status
    ;;
  openings)
    # The app as a phone runs it: optimized, with the debug build's seeds and probe still in.
    settings+=(SWIFT_OPTIMIZATION_LEVEL=-O GCC_OPTIMIZATION_LEVEL=s)
    folder="$PWD/build/openings-notes"
    rm -rf "$folder"
    mkdir -p "$folder"
    status=0
    note_openings "$folder" &
    notes=$!
    disown "$notes"
    export TEST_RUNNER_OPENINGS_FOLDER="$folder"
    ui_tests OpeningTests openings || status=$?
    kill "$notes" 2>/dev/null || true
    [[ -n "$(ls "$folder"/*.txt 2>/dev/null)" ]] || exit "$status"
    note_launches "$folder"
    echo "ios: milliseconds of main-thread work, a turn at a time, for each opening:"
    sed 's/^/ios: opening /' "$folder/turns.log" || true
    for file in "$folder"/*.txt; do
      echo "ios: sample-begin $(basename "$file" .txt)"
      xz -9 -c "$file" | base64 -b 76
      echo "ios: sample-end"
    done
    exit "$status"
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
  slowest)
    # A clean build into its own folder, so every file is type-checked and
    # the timers never reach the normal build's compilation cache. The
    # timings are compiler output, not warnings, so they can't fail the build.
    log="$PWD/build/slowest.log"
    mkdir -p "$PWD/build"
    rm -rf "$PWD/build/SlowestData"
    (cd Packages/TopsetKit && xcodebuild build-for-testing \
      -scheme TopsetKit-Package \
      -destination "$build_destination" -derivedDataPath "$PWD/../../build/SlowestData" \
      ARCHS=arm64 CODE_SIGNING_ALLOWED=NO COMPILATION_CACHE_ENABLE_CACHING=NO COMPILER_INDEX_STORE_ENABLE=NO \
      OTHER_SWIFT_FLAGS='$(inherited) -Xfrontend -debug-time-function-bodies -Xfrontend -debug-time-expression-type-checking') \
      >"$log" 2>&1 || {
      tail -40 "$log"
      exit 65
    }
    node ../../scripts/slowTypeChecks.ts "$log" "${2:-50}"
    ;;
  *)
    echo "usage: scripts/xcode.sh build|test|screenshots|store|sweep|journey|month|lifters|night|flows [shard]|perf|openings|run [--seed name]|logs|slowest [ms]" >&2
    exit 64
    ;;
esac
