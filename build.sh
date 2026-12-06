#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

xcodebuild -quiet -scheme QuickChat -configuration Release -destination 'generic/platform=macOS' \
    -derivedDataPath "$PWD/.build/xcode" CODE_SIGNING_ALLOWED=NO "ARCHS=${QUICK_CHAT_ARCHS:-$(uname -m)}"
BIN_DIR="$PWD/.build/xcode/Build/Products/Release"
PACKAGES="$PWD/.build/xcode/SourcePackages"
FINAL="$PWD/build/Quick Chat.app"
mkdir -p "$PWD/build"
STAGING=$(mktemp -d "$PWD/build/.staging.XXXXXX")
trap 'rm -rf -- "$STAGING"' EXIT
APP="$STAGING/Quick Chat.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"
cp "$BIN_DIR/QuickChat" "$APP/Contents/MacOS/QuickChat"
cp Info.plist "$APP/Contents/Info.plist"

# Xcode's SwiftPM accessors look in the app's standard Resources directory.
BUNDLE="$BIN_DIR/QuickChat_QuickChat.bundle"
if [[ ! -d "$BUNDLE" ]]; then
    echo "SwiftPM did not produce $BUNDLE." >&2
    exit 1
fi
ditto "$BUNDLE" "$APP/Contents/Resources/QuickChat_QuickChat.bundle"

FRAMEWORK="$PACKAGES/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework"
if [[ ! -d "$FRAMEWORK" ]]; then
    echo "Xcode did not resolve $FRAMEWORK." >&2
    exit 1
fi
ditto "$FRAMEWORK" "$APP/Contents/Frameworks/Sparkle.framework"
cp "$PACKAGES/checkouts/Sparkle/LICENSE" "$APP/Contents/Resources/Sparkle-LICENSE.txt"

codesign --force --sign "${CODE_SIGN_IDENTITY:--}" "$APP"
codesign --verify --deep --strict "$APP"
if [[ -e "$FINAL" ]]; then mv "$FINAL" "$STAGING/previous.app"; fi
mv "$APP" "$FINAL"
printf '%s\n' "$FINAL"
