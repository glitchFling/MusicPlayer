#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ "$(uname -s)" != Darwin ]]; then
  echo "Building an iOS app requires macOS with Xcode." >&2
  exit 1
fi

: "${DEVELOPMENT_TEAM:?Set DEVELOPMENT_TEAM to your Apple development team ID.}"
: "${PRODUCT_BUNDLE_IDENTIFIER:?Set PRODUCT_BUNDLE_IDENTIFIER to your registered app ID.}"

xcodebuild -version
bash Scripts/generate-ios-project.sh
output_dir="$PWD/build/ios"
staging_dir="$(mktemp -d)"
trap 'rm -rf -- "$staging_dir"' EXIT

xcodebuild -project MusicPlayer.xcodeproj -scheme MusicPlayer \
  -configuration Release -destination "generic/platform=iOS" \
  -derivedDataPath "$output_dir/DerivedData" \
  -allowProvisioningUpdates \
  CODE_SIGNING_ALLOWED=YES CODE_SIGNING_REQUIRED=YES CODE_SIGN_STYLE=Automatic \
  CODE_SIGN_IDENTITY="Apple Development" \
  DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" PRODUCT_BUNDLE_IDENTIFIER="$PRODUCT_BUNDLE_IDENTIFIER" \
  build

app="$output_dir/DerivedData/Build/Products/Release-iphoneos/MusicPlayer.app"
codesign --verify --strict "$app"
test -f "$app/embedded.mobileprovision"
mkdir "$staging_dir/Payload"
ditto "$app" "$staging_dir/Payload/MusicPlayer.app"
(cd "$staging_dir" && zip -qr MusicPlayer.ipa Payload)
mv -f "$staging_dir/MusicPlayer.ipa" "$output_dir/MusicPlayer.ipa"
echo "$output_dir/MusicPlayer.ipa"
