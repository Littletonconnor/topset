#!/usr/bin/env bash
# Compiles the whole iPhone app on Linux and runs its tests: every TopsetKit
# target, the widgets, the Apple Watch app and the Xcode targets' own folders,
# with the real Swift compiler and warnings as errors. So a Swift change is
# proven in Linux CI and by cloud agents before a Mac sees it.
#
#   scripts/linux.sh                  everything, then the tests again as if on other days
#   scripts/linux.sh target <Target>  compile one target, such as Home
#   scripts/linux.sh test <Target>    one test target, such as HomeTests
#
# Apple's frameworks are stand-ins (StandIns/README.md): declarations of what
# the app uses, some working and some empty. The tests in
# StandIns/mac-only-tests.txt need the real ones and are skipped. APITypes, the
# types generated from openapi.json, builds here and nowhere else.
#
# scripts/linuxKit.ts writes the package into build/kit. Uses `swift` when the
# installed one is the version in the repo's .swift-version, else that
# version's official `swift` Docker image, else fails: a skipped test let
# `verify` pass on code nothing had run. Only a Mac may skip.
set -euo pipefail

cd "$(dirname "$0")/.."
ios="$PWD"
repo="$(cd ../.. && pwd)"
version=$(tr -d '[:space:]' <"$repo/.swift-version")

if [[ "$(uname)" == "Darwin" ]]; then
  echo "swift:test: skipped on macOS, where scripts/xcode.sh test runs every target."
  exit 0
fi

scratch="$ios/build/kit"
# Keeps .build, so a second run (or CI's cached copy) compiles only what changed.
mapfile -t mac_only < <(node "$repo/scripts/linuxKit.ts")
skip=()
for name in "${mac_only[@]}"; do skip+=(--skip "$name"); done

# The simulated edge-case lifters' recorded year, from the TypeScript on this
# commit, for TrainingTests to replay through the Swift port.
node "$repo/packages/training/test/writeSimLifters.ts" "$ios/build/sim-lifters.json"

hint() {
  echo "swift:test: if the error says an Apple API doesn't exist and it does, declare it (apps/ios/StandIns/README.md)." >&2
}
trap '[[ $? -eq 0 ]] || hint' EXIT

# Reads and taps through every screen, in a process of its own (StandIns/Tests).
whole_app="^WholeAppTests\\.WholeAppTests"

case "${1:-all}" in
  target) run=(swift build --target "${2:?name a target, such as Home}") ;;
  test) run=(swift test "${skip[@]}" --skip "$whole_app" --filter "^${2:?name a test target, such as HomeTests}\\.") ;;
  *) run=(swift test "${skip[@]}" --skip "$whole_app") ;;
esac
options=(--package-path "$scratch" -Xswiftc -diagnostic-style=llvm)
run+=("${options[@]}")

# Errors name the app's own files and the modules it imports, not their copies. Of some 4,000 tests, only the failures are printed.
app_paths() {
  sed -E \
    -e "s#$scratch/StandIns/#apps/ios/StandIns/Sources/#g" \
    -e "s#$scratch/Sources/(Topset[A-Za-z]*)/#apps/ios/\\1/#g" \
    -e "s#$scratch/#apps/ios/Packages/TopsetKit/#g" \
    -e "s#'FoundationGaps'#'Foundation'#g" \
    -e "/no rule to process file .*xcassets/d" \
    -e "/^(◇|✔) (Suite|Test (case|\")) ?/d" \
    -e "/^(◇|✔) Test [A-Za-z]+\(.*(started|passed after .* seconds)\.$/d"
}

if command -v swift >/dev/null 2>&1 && swift --version 2>/dev/null | grep -q "Swift version $version "; then
  kit() { "$@" 2>&1 | app_paths; }
elif command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
  # Behind an HTTPS proxy, as in a cloud sandbox, the container shares the
  # host's network and proxy settings to fetch the package's dependencies.
  proxy=()
  for name in HTTPS_PROXY HTTP_PROXY NO_PROXY SSL_CERT_FILE GIT_SSL_CAINFO; do
    if [[ -n "${!name:-}" ]]; then
      proxy+=(-e "$name")
      [[ "$name" == *CERT* || "$name" == *CAINFO ]] && proxy+=(-v "$(dirname "${!name}"):$(dirname "${!name}"):ro")
    fi
  done
  [[ ${#proxy[@]} -gt 0 ]] && proxy+=(--network host)
  kit() {
    docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -e TOPSET_DAYS_AHEAD -e TAP_TRAIL "${proxy[@]}" \
      -v "$repo:$repo" -w "$repo" "swift:$version-noble" "$@" 2>&1 | app_paths
  }
else
  echo "swift:test: needs swift $version or Docker, and neither is running. In a cloud session start Docker with \`setsid nohup dockerd >/tmp/dockerd.log 2>&1 &\`." >&2
  exit 1
fi

kit "${run[@]}"
if [[ $# -eq 0 || "$*" == "test WholeAppTests" ]]; then
  # Side by side: each is a process, so none changes another's lifter.
  parts=()
  # Every suite there is, so a new one can't be left out and never run.
  for part in $(sed -nE 's/^    struct ([A-Za-z]+) \{$/\1/p' StandIns/Tests/WholeAppTests/WholeAppTests+*.swift); do
    # On a Monday every demo lifter with a program has a workout for screens to agree on and Today to start.
    # From Friday the friends lifter is eight days without one, and Today asks about the missed week instead.
    ahead=${TOPSET_DAYS_AHEAD:-0}
    [[ $part == SameEverywhere || $part == HomeOrder ]] && ahead=$(((8 - $(date +%u)) % 7))
    TOPSET_DAYS_AHEAD=$ahead kit swift test --filter "$whole_app/$part/" "${options[@]}" --skip-build --ignore-lock &
    parts+=("$!")
  done
  failed=0
  for part in "${parts[@]}"; do wait "$part" || failed=1; done
  [[ $failed -eq 0 ]]
fi

# A test that only fails at a week's edge or in a new month passes today and
# breaks main later, so the tests also run on the coming Sunday and on the last
# day of the month (StandIns/Sources/FoundationGaps/AnotherDay.swift).
if [[ $# -eq 0 ]]; then
  sunday=$((7 - $(date +%u)))
  month_end=$(($(date -d "$(date +%Y-%m-01) +1 month -1 day" +%-d) - $(date +%-d)))
  for days in $(printf '%s\n' "$sunday" "$month_end" | sort -un); do
    [[ $days -eq 0 ]] && continue
    echo "swift:test: again as if on $(date -d "+$days days" "+%A %-d %B")"
    TOPSET_DAYS_AHEAD=$days kit "${run[@]}" --skip-build
  done
fi
