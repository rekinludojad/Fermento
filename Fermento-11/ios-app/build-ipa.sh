#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

BUILD_DIR="$ROOT/build"
ARCHIVE_PATH="$BUILD_DIR/Fermento.xcarchive"
PAYLOAD_DIR="$BUILD_DIR/Payload"
IPA_PATH="$BUILD_DIR/Fermento-11-unsigned.ipa"
DERIVED="$BUILD_DIR/DerivedData"

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

echo "==> Generating Xcode project"
xcodegen generate --spec project.yml

echo "==> Archiving unsigned Fermento 11"
xcodebuild archive \
  -project Fermento.xcodeproj \
  -scheme Fermento \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath "$ARCHIVE_PATH" \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  AD_HOC_CODE_SIGNING_ALLOWED=NO

APP_PATH="$ARCHIVE_PATH/Products/Applications/Fermento.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "Archive did not produce Fermento.app" >&2
  exit 1
fi

echo "==> Packaging IPA"
mkdir -p "$PAYLOAD_DIR"
cp -R "$APP_PATH" "$PAYLOAD_DIR/Fermento.app"
(
  cd "$BUILD_DIR"
  rm -f "$IPA_PATH"
  zip -qry "$IPA_PATH" Payload
)

echo "==> Validating IPA"
TMP_CHECK="$BUILD_DIR/ipa-check"
rm -rf "$TMP_CHECK"
mkdir -p "$TMP_CHECK"
unzip -q "$IPA_PATH" -d "$TMP_CHECK"

if [[ ! -d "$TMP_CHECK/Payload/Fermento.app" ]]; then
  echo "IPA root must contain Payload/Fermento.app" >&2
  exit 1
fi

INFO="$TMP_CHECK/Payload/Fermento.app/Info.plist"
if [[ ! -f "$INFO" ]]; then
  echo "Missing Info.plist" >&2
  exit 1
fi

BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$INFO")"
if [[ "$BUNDLE_ID" != "com.rekinludojad.fermento11" ]]; then
  echo "Unexpected bundle ID: $BUNDLE_ID" >&2
  exit 1
fi

APP_NAME="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$INFO")"
if [[ "$APP_NAME" != "Fermento 11" ]]; then
  echo "Unexpected app display name: $APP_NAME" >&2
  exit 1
fi

EXECUTABLE="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$INFO")"
if [[ ! -f "$TMP_CHECK/Payload/Fermento.app/$EXECUTABLE" ]]; then
  echo "Missing executable $EXECUTABLE" >&2
  exit 1
fi

if [[ ! -d "$TMP_CHECK/Payload/Fermento.app/PlugIns/FermentoWidgets.appex" ]]; then
  echo "Missing embedded FermentoWidgets.appex" >&2
  ls -la "$TMP_CHECK/Payload/Fermento.app/PlugIns" >&2 || true
  exit 1
fi

echo "IPA ready: $IPA_PATH"
echo "Bundle ID: $BUNDLE_ID"
echo "App name: $APP_NAME"
echo "Executable: $EXECUTABLE"
