#!/bin/sh
# Compiles Kreen and packages it as build/Kreen.app.
set -e
cd "$(dirname "$0")"

swift build -c release

APP=build/Kreen.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
cp "$(swift build -c release --show-bin-path)/Kreen" "$APP/Contents/MacOS/Kreen"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>Kreen</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleLocalizations</key>
    <array><string>en</string><string>pt-BR</string><string>es</string></array>
    <key>CFBundleIdentifier</key><string>dev.kreen.Kreen</string>
    <key>CFBundleName</key><string>Kreen</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSBonjourServices</key>
    <array><string>_adb-tls-pairing._tcp</string><string>_adb-tls-connect._tcp</string></array>
    <key>NSLocalNetworkUsageDescription</key><string>Kreen uses the local network to connect to your phone over Wi-Fi.</string>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "Done: $APP"
