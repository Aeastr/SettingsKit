#!/bin/zsh
set -eu
cd "${0:A:h}/.."
ACTION=test
case "${1:-}" in
  --build-only) ACTION=build ;;
  '') ;;
  *) print -u2 'Usage: Tools/build.sh [--build-only]'; exit 2 ;;
esac
PROJECT_DIR="${PWD:A}"
BUILD_KEY=$(print -rn "$PROJECT_DIR" | shasum -a 256 | cut -c1-12)
BUILD_DIR="/private/tmp/settingskit-replica-derived-$BUILD_KEY"
LOCK_DIR="$BUILD_DIR.lock"
if ! mkdir "$LOCK_DIR" 2>/dev/null; then
  print -u2 "Validation is already owned by: $(cat "$LOCK_DIR/owner" 2>/dev/null)."
  exit 1
fi
print "SystemSettingsReplica pid=$$ project=$PROJECT_DIR outputs=$BUILD_DIR" > "$LOCK_DIR/owner"
cleanup() {
  rm -rf "$BUILD_DIR"
  rm -f "$LOCK_DIR/owner"
  rmdir "$LOCK_DIR"
}
trap cleanup EXIT
FREE_KB=$(df -k /private/tmp | tail -1 | awk '{print $4}')
if (( FREE_KB < 20 * 1024 * 1024 )); then
  print -u2 'At least 20 GB free is required for validation.'
  exit 1
fi
xcodebuild -project SystemSettingsReplica.xcodeproj -scheme SystemSettingsReplica \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath "$BUILD_DIR" \
  CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO "$ACTION"
APP="/private/tmp/settingskit-replica-deliverables/System Settings Demo.app"
mkdir -p "${APP:h}"
rm -rf "$APP"
ditto "$BUILD_DIR/Build/Products/Debug/System Settings Demo.app" "$APP"
xattr -cr "$APP"
codesign --force --sign - "$APP"
print "Built $APP"
