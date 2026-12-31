#!/usr/bin/env bash
# Archives the Topset app and uploads it to TestFlight.
#
#   scripts/testflight.sh <build-number>
#
# Needs a Mac with Xcode 26 and these environment variables:
#   APPLE_TEAM_ID      the ten-character Team ID from developer.apple.com › Account
#   ASC_KEY_ID         the App Store Connect API key's Key ID
#   ASC_ISSUER_ID      the Issuer ID shown above the Team Keys table
#   ASC_KEY_PATH       path to the key's .p8 file
#
# MARKETING_VERSION, when set, replaces the project's version (a release tag
# sets it).
#
# And, to make crash reports readable, SENTRY_AUTH_TOKEN: a Sentry
# organization token. With it, the archive's debug symbols (dSYMs) go to
# Sentry, which turns the addresses in a crash's stack trace into function
# names, files and lines. Without it the upload is skipped.
#
# Signing is cloud-managed: the archive is built unsigned, then the export
# step asks Apple, through the API key, to sign it with the team's
# cloud-managed distribution certificate and an App Store profile it creates
# itself. No certificate, profile or keychain lives in CI. Building the
# archive unsigned stops Xcode creating a new development certificate on
# every run, which Apple caps per team. The key needs the Admin role, because
# only Admin keys may use cloud-managed distribution certificates.
set -euo pipefail

cd "$(dirname "$0")/.."

build_number="${1:?usage: scripts/testflight.sh <build-number>}"
: "${APPLE_TEAM_ID:?set APPLE_TEAM_ID}"
: "${ASC_KEY_ID:?set ASC_KEY_ID}"
: "${ASC_ISSUER_ID:?set ASC_ISSUER_ID}"
: "${ASC_KEY_PATH:?set ASC_KEY_PATH}"

bundle_id="app.topset.Topset"
out="$PWD/build/testflight"
archive="$out/Topset.xcarchive"
rm -rf "$out"
mkdir -p "$out"

auth=(
  -allowProvisioningUpdates
  -authenticationKeyPath "$ASC_KEY_PATH"
  -authenticationKeyID "$ASC_KEY_ID"
  -authenticationKeyIssuerID "$ASC_ISSUER_ID"
)

echo "testflight: archiving build $build_number"
xcodebuild archive -quiet \
  -project Topset.xcodeproj -scheme Topset -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath "$archive" -derivedDataPath "$out/DerivedData" \
  DEVELOPMENT_TEAM="$APPLE_TEAM_ID" \
  CURRENT_PROJECT_VERSION="$build_number" \
  ${MARKETING_VERSION:+MARKETING_VERSION="$MARKETING_VERSION"} \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""

# Export reads each bundle's identity from its existing signature. An ad hoc
# signature with the App ID, team and capabilities gives it one without any
# certificate; export then replaces it with the real distribution signature
# and a profile carrying the same capabilities. The Watch app and the widget
# and share extensions are signed first, because the app's signature covers them.
app="$archive/Products/Applications/Topset.app"
watch="$app/Watch/TopsetWatch.app"
app_group="<key>com.apple.security.application-groups</key><array><string>group.$bundle_id</string></array>"
healthkit="<key>com.apple.developer.healthkit</key><true/><key>com.apple.developer.healthkit.access</key><array/>"
adhoc_sign() { # <bundle> <bundle id> <extra entitlements>
  cat >"$out/adhoc.entitlements" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>application-identifier</key><string>$APPLE_TEAM_ID.$2</string>
  <key>com.apple.developer.team-identifier</key><string>$APPLE_TEAM_ID</string>
  <key>get-task-allow</key><false/>
  $3
</dict>
</plist>
EOF
  codesign --force --sign - --entitlements "$out/adhoc.entitlements" --generate-entitlement-der "$1"
}
# Embedded frameworks, such as Sentry's, come out of the unsigned archive
# without a valid signature, and export rejects the upload unless each one
# has an identity to replace, so they get a plain ad hoc signature first.
shopt -s nullglob
for framework in "$app"/Frameworks/*.framework "$app"/Frameworks/*.dylib; do
  codesign --force --sign - --timestamp=none "$framework"
done
shopt -u nullglob
adhoc_sign "$app/PlugIns/TopsetWidgets.appex" "$bundle_id.Widgets" "$app_group"
adhoc_sign "$app/PlugIns/TopsetShare.appex" "$bundle_id.Share" "$app_group"
adhoc_sign "$watch/PlugIns/TopsetWatchFace.appex" "$bundle_id.watchkitapp.Face" ""
sign_watch() { adhoc_sign "$watch" "$bundle_id.watchkitapp" "$healthkit"; }
sign_watch
sign_app() {
  adhoc_sign "$app" "$bundle_id" \
  "$app_group $healthkit
  <key>com.apple.developer.healthkit.background-delivery</key><true/>
  <key>com.apple.developer.associated-domains</key><array><string>applinks:mcp.gettopset.app</string></array>
  <key>com.apple.developer.applesignin</key><array><string>Default</string></array>
  <key>com.apple.developer.usernotifications.time-sensitive</key><true/>"
}
sign_app

# destination=upload sends the signed build straight to App Store Connect,
# where it appears in TestFlight once Apple finishes processing it.
cat >"$out/ExportOptions.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>$APPLE_TEAM_ID</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
  <key>uploadSymbols</key><true/>
</dict>
</plist>
EOF

echo "testflight: signing and uploading build $build_number"
upload() {
  scripts/past-timeouts.sh xcodebuild -exportArchive \
    -archivePath "$archive" \
    -exportOptionsPlist "$out/ExportOptions.plist" \
    -exportPath "$out/export" \
    "${auth[@]}"
}
# The complication and the Watch app each have their own App ID and profile. A
# problem with one must not keep the rest from testers, so the build goes up
# without the complication, then without the Watch app, and says so. Apple not
# answering is no problem with either, so nothing is left out for it.
if upload; then
  :
elif (($? == 75)); then
  echo "::error::Apple's servers did not answer, so build $build_number did not upload."
  exit 75
else
  echo "::warning::Build $build_number did not upload with the Watch complication in it. Trying without it."
  rm -rf "$watch/PlugIns/TopsetWatchFace.appex"
  sign_watch
  sign_app
  if upload; then
    :
  elif (($? == 75)); then
    exit 75
  else
    echo "::warning::Build $build_number did not upload with the Watch app in it. Trying the iPhone app alone."
    rm -rf "$app/Watch"
    sign_app
    upload
  fi
fi

echo "testflight: uploaded build $build_number"

# The Sentry project the app reports to; see CrashReporting.swift.
sentry_org="connor-littleton"
sentry_project="topset-ios"
sentry_cli_version="3.8.4"
sentry_cli_sha256="b13d1efc827ba06b202e539c44e3ba3633b9b3f028e415de3392f320225ed91b"
# Runs as an `if` condition, where `set -e` does not apply, so every step
# returns on failure itself: a binary that fails its checksum never runs.
upload_symbols() {
  local cli="$out/sentry-cli"
  curl -sSfL -o "$cli" \
    "https://github.com/getsentry/sentry-cli/releases/download/$sentry_cli_version/sentry-cli-Darwin-universal" ||
    return 1
  echo "$sentry_cli_sha256  $cli" | shasum -a 256 -c - || { rm -f "$cli"; return 1; }
  chmod +x "$cli" || return 1
  "$cli" debug-files upload --include-sources \
    --org "$sentry_org" --project "$sentry_project" "$archive/dSYMs"
}
if [[ -z "${SENTRY_AUTH_TOKEN:-}" ]]; then
  echo "testflight: no SENTRY_AUTH_TOKEN; crash reports will not be symbolicated"
elif upload_symbols; then
  echo "testflight: uploaded debug symbols to Sentry"
else
  # The build is already in TestFlight; unreadable crash reports are not worth failing it.
  echo "::warning::Debug symbols did not reach Sentry, so crashes in build $build_number will show addresses only."
fi
