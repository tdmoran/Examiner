#!/bin/bash
# Build and run ClawkinsVoice as a proper .app bundle (needed for mic permissions)
set -euo pipefail

APP_NAME="ClawkinsVoice"
BUILD_DIR=".build/debug"
APP_BUNDLE="$HOME/Applications/$APP_NAME.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS="$CONTENTS/MacOS"

echo "Building $APP_NAME..."
swift build

echo "Installing to ~/Applications..."
mkdir -p "$MACOS"

# Write Info.plist only if missing (preserves mic permission grant)
if [ ! -f "$CONTENTS/Info.plist" ]; then
cat > "$CONTENTS/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>ClawkinsVoice</string>
    <key>CFBundleIdentifier</key>
    <string>com.openclaw.clawkinsvoice</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleExecutable</key>
    <string>ClawkinsVoice</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSUIElement</key>
    <false/>
    <key>NSMicrophoneUsageDescription</key>
    <string>ClawkinsVoice needs microphone access for voice chat with Clawkins.</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST
fi

# Copy binary and resources
cp "$BUILD_DIR/$APP_NAME" "$MACOS/$APP_NAME"
mkdir -p "$CONTENTS/Resources"
cp "Sources/ClawkinsVoice/App/icon.png" "$CONTENTS/Resources/icon.png" 2>/dev/null || true

# Codesign to maintain stable identity for TCC (mic permission)
codesign --force --sign - --entitlements /dev/stdin "$APP_BUNDLE" << 'ENTITLEMENTS'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.device.audio-input</key>
    <true/>
</dict>
</plist>
ENTITLEMENTS

echo "Launching $APP_NAME..."
open "$APP_BUNDLE"
