# Releasing Quick Chat

Quick Chat checks the `appcast.xml` asset of the latest stable GitHub release. Each appcast points to the DMG for its own version. Keep both assets together when publishing a release, and keep the `Quick-Chat.dmg` filename so the existing download link works.

Users upgrading from 1.3.1 or earlier install the first release with Sparkle from the DMG. After that, they can use **Check for Updates…** in the menu bar or wait for a notification. The app checks in the background and offers the update before installing it.

1. Increase both `CFBundleShortVersionString` and `CFBundleVersion` in `Info.plist`. Add a matching version heading to `CHANGELOG.md`.
2. Download and extract the full Sparkle release archive for the version in `Package.swift`. Its `bin` directory contains the signing tools.
3. Run `bash prepare-release.sh /path/to/Sparkle/bin` on the Mac that holds the release key. This builds a universal app and writes `Quick-Chat.dmg` and `appcast.xml` to `build/releases/vVERSION/`.
4. Create a draft GitHub release for the matching tag and upload both files before publishing it as the latest release. Test an in-app update from the previous updater-enabled build after publishing.

Sparkle signs the DMG and appcast with the private key in the login Keychain under `dev.lexlexlex.quickchat`. `Info.plist` contains the matching public key. Keep a secure backup of the private key. On a new release Mac, import the same key with Sparkle's `generate_keys --account dev.lexlexlex.quickchat -f /path/to/backup`. Creating a different key breaks updates for installed copies.

The DMG uses the app's current code signing setup. Sparkle's signatures authenticate in-app downloads. Apple notarization is a separate step for the initial DMG install.
