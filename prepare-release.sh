#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

SPARKLE_BIN=${1:?Usage: bash prepare-release.sh /path/to/Sparkle/bin}
KEY_ACCOUNT=dev.lexlexlex.quickchat
REPO_URL=https://github.com/lexlexlexdev/quick-chat
PLIST_BUDDY=/usr/libexec/PlistBuddy
VERSION=$("$PLIST_BUDDY" -c 'Print :CFBundleShortVersionString' Info.plist)
PUBLIC_KEY=$("$PLIST_BUDDY" -c 'Print :SUPublicEDKey' Info.plist)
DESTINATION="$PWD/build/releases/v$VERSION"

if [[ ! -x "$SPARKLE_BIN/generate_keys" || ! -x "$SPARKLE_BIN/generate_appcast" || ! -x "$SPARKLE_BIN/sign_update" ]]; then
    echo 'Pass the bin directory from the Sparkle release archive.' >&2
    exit 1
fi
if ! KEYCHAIN_PUBLIC_KEY=$("$SPARKLE_BIN/generate_keys" --account "$KEY_ACCOUNT" -p) || [[ "$KEYCHAIN_PUBLIC_KEY" != "$PUBLIC_KEY" ]]; then
    echo "The Sparkle key in Keychain must match SUPublicEDKey in Info.plist (account: $KEY_ACCOUNT)." >&2
    exit 1
fi
if [[ -e "$DESTINATION" ]]; then
    echo "Release files already exist at $DESTINATION." >&2
    exit 1
fi

QUICK_CHAT_ARCHS='arm64 x86_64' ./build.sh
APP="$PWD/build/Quick Chat.app"
ARCHITECTURES=$(lipo -archs "$APP/Contents/MacOS/QuickChat")
for architecture in arm64 x86_64; do
    if [[ " $ARCHITECTURES " != *" $architecture "* ]]; then
        echo "The release app is missing the $architecture slice." >&2
        exit 1
    fi
done

STAGING=$(mktemp -d "$PWD/build/.release.XXXXXX")
trap 'rm -rf -- "$STAGING"' EXIT
mkdir -p "$STAGING/image" "$STAGING/assets"
ditto "$APP" "$STAGING/image/Quick Chat.app"
ln -s /Applications "$STAGING/image/Applications"
hdiutil create -quiet -volname 'Quick Chat' -srcfolder "$STAGING/image" -fs APFS -format ULFO "$STAGING/assets/Quick-Chat.dmg"

awk -v heading="## $VERSION" '$0 == heading { found = 1; next } /^## / && found { exit } found' CHANGELOG.md \
    > "$STAGING/assets/Quick-Chat.md"
"$SPARKLE_BIN/generate_appcast" --account "$KEY_ACCOUNT" --embed-release-notes --maximum-deltas 0 \
    --link "$REPO_URL" --download-url-prefix "$REPO_URL/releases/download/v$VERSION/" "$STAGING/assets"
"$SPARKLE_BIN/sign_update" --account "$KEY_ACCOUNT" --verify "$STAGING/assets/appcast.xml"

SIGNATURE=$(xmllint --xpath 'string(//enclosure/@*[local-name()="edSignature"])' "$STAGING/assets/appcast.xml")
"$SPARKLE_BIN/sign_update" --account "$KEY_ACCOUNT" --verify "$STAGING/assets/Quick-Chat.dmg" "$SIGNATURE"

mkdir -p "$DESTINATION"
mv "$STAGING/assets/Quick-Chat.dmg" "$STAGING/assets/appcast.xml" "$DESTINATION/"
printf 'Release files: %s\n' "$DESTINATION"
