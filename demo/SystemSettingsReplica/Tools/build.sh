#!/bin/zsh
set -eu
cd "${0:A:h}/.."
BUILD_DIR="/private/tmp/settingskit-replica-build"
LOCK_DIR="/private/tmp/settingskit-replica-validation.lock"
if ! mkdir "$LOCK_DIR" 2>/dev/null; then
  print "Validation is already owned by: $(cat "$LOCK_DIR/owner" 2>/dev/null). Check that task before retrying."
  exit 1
fi
print "SystemSettingsReplica pid=$$ project=$PWD" > "$LOCK_DIR/owner"
trap 'rm -f "$LOCK_DIR/owner"; rmdir "$LOCK_DIR"' EXIT
FREE_KB=$(df -k "$PWD" | tail -1 | awk '{print $4}')
if (( FREE_KB < 20 * 1024 * 1024 )); then
  print 'At least 20 GB free is required for validation.'
  exit 1
fi
SDK_PATH="$(xcrun --show-sdk-path)"
SDK_VERSION="$(xcrun --show-sdk-version)"
SWIFT_ACTION="test"
if [[ "${1:-}" == "--build-only" ]]; then SWIFT_ACTION="build"; fi
swift "$SWIFT_ACTION" --sdk "$SDK_PATH" --scratch-path "$BUILD_DIR" --jobs 4 \
  -Xlinker -platform_version -Xlinker macos -Xlinker 14.0 -Xlinker "$SDK_VERSION"
APP="/private/tmp/settingskit-replica-deliverables/System Settings Demo.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BUILD_DIR/debug/SystemSettingsReplica" "$APP/Contents/MacOS/SystemSettingsReplica.new"
mv -f "$APP/Contents/MacOS/SystemSettingsReplica.new" "$APP/Contents/MacOS/SystemSettingsReplica"
cp -R "$BUILD_DIR/debug/SystemSettingsReplica_SystemSettingsReplica.bundle" "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>SystemSettingsReplica</string>
<key>CFBundleIdentifier</key><string>com.settingskit.system-settings-replica</string>
<key>CFBundleName</key><string>System Settings Demo</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
# Compile the shared Icon Composer document into the app's icon resources.
ICON_INFO="$BUILD_DIR/icon-info.plist"
xcrun actool "../../assets/icon/icon.icon" \
  --compile "$APP/Contents/Resources" \
  --platform macosx \
  --minimum-deployment-target 14.0 \
  --app-icon icon \
  --output-partial-info-plist "$ICON_INFO"
/usr/libexec/PlistBuddy -c "Merge '$ICON_INFO'" "$APP/Contents/Info.plist"
xattr -cr "$APP"
codesign --force --sign - "$APP"
print "Built $APP"
