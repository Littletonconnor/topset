#!/usr/bin/env bash
# Builds and tests the TopsetKit targets that need no Apple framework
# (Training, Contracts, APIClient) with the Linux Swift toolchain, so a Swift
# change to them is proven on Linux CI and by cloud agents, not only on a Mac.
#
#   scripts/linux.sh
#
# TopsetKit's own manifest is iOS-only and its other targets import SwiftUI
# and SwiftData, so this writes a scratch package in build/linux that links
# the three targets' folders and declares them with the same compiler
# settings. Uses `swift` when the installed one is the version in the repo's
# .swift-version, else that version's official `swift` Docker image, else
# skips (and fails in CI, which must run it).
set -euo pipefail

cd "$(dirname "$0")/.."
ios="$PWD"
repo="$(cd ../.. && pwd)"
version=$(tr -d '[:space:]' <"$repo/.swift-version")

if [[ "$(uname)" == "Darwin" ]]; then
  echo "swift:test: skipped on macOS, where scripts/xcode.sh test runs every target."
  exit 0
fi

kit="$ios/Packages/TopsetKit"
scratch="$ios/build/linux"
# Keeps .build, so a second run (or CI's cached copy) compiles only what changed.
rm -rf "$scratch/Sources" "$scratch/Tests" "$scratch/Package.swift"
mkdir -p "$scratch/Sources" "$scratch/Tests"
for target in Training Contracts APIClient; do
  ln -s "$kit/Sources/$target" "$scratch/Sources/$target"
  ln -s "$kit/Tests/${target}Tests" "$scratch/Tests/${target}Tests"
done

# The settings and dependencies come from TopsetKit's manifest, so the two
# cannot drift.
settings=$(sed -n '/^let strictSettings/,/^]/p' "$kit/Package.swift")
products=$(grep '^let [A-Za-z]*: Target.Dependency' "$kit/Package.swift")
# Sentry is iOS-only and no Linux target uses it, so its lines are left out.
products=$(grep -v -i 'sentry' <<<"$products")
dependencies=$(sed -n '/^    dependencies: \[/,/^    \],/p' "$kit/Package.swift" | grep -v -i 'sentry')
cat >"$scratch/Package.swift" <<EOF
// swift-tools-version: 6.2
// Written by apps/ios/scripts/linux.sh. Do not edit.
import PackageDescription

$settings

$products

let package = Package(
    name: "TopsetKitLinux",
$dependencies
    targets: [
        .target(name: "Training"),
        .target(name: "Contracts", dependencies: [openAPIRuntime]),
        .target(name: "APIClient", dependencies: ["Contracts", openAPIRuntime, httpTypes]),
        .testTarget(name: "TrainingTests", dependencies: ["Training"]),
        .testTarget(name: "ContractsTests", dependencies: ["Contracts"]),
        .testTarget(name: "APIClientTests", dependencies: ["APIClient", "Contracts"]),
    ]
)

for target in package.targets {
    target.swiftSettings = (target.swiftSettings ?? []) + strictSettings
}
EOF

# The simulated edge-case lifters' recorded year, from the TypeScript on this
# commit, for TrainingTests to replay through the Swift port.
node "$repo/packages/training/test/writeSimLifters.ts" "$ios/build/sim-lifters.json"

run=(swift test --package-path "$scratch" -Xswiftc -warnings-as-errors)
if command -v swift >/dev/null 2>&1 && swift --version 2>/dev/null | grep -q "Swift version $version "; then
  "${run[@]}"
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
  docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp "${proxy[@]}" -v "$repo:$repo" -w "$repo" "swift:$version-noble" "${run[@]}"
elif [[ -n "${CI:-}" ]]; then
  echo "swift:test: needs swift $version or Docker, and CI must run it." >&2
  exit 1
else
  echo "swift:test: skipped, neither swift $version nor Docker is installed."
fi
