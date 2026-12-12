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
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""

# Export reads each bundle's identity from its existing signature. An ad hoc
# signature with the App ID, team and capabilities gives it one without any
# certificate; export then replaces it with the real distribution signature
# and a profile carrying the same capabilities. The widget extension is
# signed first, because the app's signature covers it.
app="$archive/Products/Applications/Topset.app"
group="group.$bundle_id"
adhoc_sign() { # <bundle> <bundle id> <extra entitlements>
  cat >"$out/adhoc.entitlements" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>application-identifier</key><string>$APPLE_TEAM_ID.$2</string>
  <key>com.apple.developer.team-identifier</key><string>$APPLE_TEAM_ID</string>
  <key>get-task-allow</key><false/>
  <key>com.apple.security.application-groups</key><array><string>$group</string></array>
  $3
</dict>
</plist>
EOF
  codesign --force --sign - --entitlements "$out/adhoc.entitlements" --generate-entitlement-der "$1"
}
adhoc_sign "$app/PlugIns/TopsetWidgets.appex" "$bundle_id.Widgets" ""
adhoc_sign "$app" "$bundle_id" \
  "<key>com.apple.developer.applesignin</key><array><string>Default</string></array>
  <key>com.apple.developer.healthkit</key><true/><key>com.apple.developer.healthkit.access</key><array/>"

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
xcodebuild -exportArchive \
  -archivePath "$archive" \
  -exportOptionsPlist "$out/ExportOptions.plist" \
  -exportPath "$out/export" \
  "${auth[@]}"

echo "testflight: uploaded build $build_number"
