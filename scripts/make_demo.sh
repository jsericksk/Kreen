#!/bin/sh
# Records the README demo and replaces Resources/demo.gif. Needs ffmpeg (brew install ffmpeg).
# The window opens and takes focus for about 40 seconds.
# `make_demo.sh <scene>` records one scene, such as `browse`, to build/<scene>.mp4, leaving the GIF alone.
set -e
cd "$(dirname "$0")/.."
SCENE=${1:-}

command -v ffmpeg >/dev/null || { echo "ffmpeg not found: brew install ffmpeg"; exit 1; }

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"; defaults delete dev.kreen.Demo >/dev/null 2>&1 || true' EXIT
mkdir -p "$WORK/files" "$WORK/frames"

# Its own build folder, so the demo code never reaches the normal app.
BUILD="swift build -c release --scratch-path .build/demo -Xswiftc -DDEMO"
$BUILD

APP="$WORK/KreenDemo.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$($BUILD --show-bin-path)/Kreen" "$APP/Contents/MacOS/Kreen"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>Kreen</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleIdentifier</key><string>dev.kreen.Demo</string>
    <key>CFBundleName</key><string>Kreen</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP"

# Invented content: two videos made from two of the drawn screens, and three screenshots.
swift scripts/demo_files.swift "$WORK/files"
(
    cd "$WORK/files"
    video() {
        ffmpeg -v error -loop 1 -i "$1" -t 4 -r 10 -pix_fmt yuv420p "$2"
        rm "$1"
        touch -t "$3" "$2"
    }
    shot() {
        mv "$1" "$2"
        touch -t "$3" "$2"
    }
    video recipe.png "Recording 2026-12-21 18.30.11.mp4" 202612211830
    video fitness.png "Recording 2026-12-19 07.52.40.mp4" 202612190752
    shot chat.png "Screenshot 2026-12-23 21.05.33.png" 202612232105
    shot music.png "Screenshot 2026-12-22 16.40.12.png" 202612221640
    shot photos.png "Screenshot 2026-12-20 11.17.58.png" 202612201117
    mv weather.png ../new-shot.png
)

defaults write dev.kreen.Demo language -string en
defaults write dev.kreen.Demo AppleLanguages -array en
defaults write dev.kreen.Demo AppleLocale -string en_US
open -W -n --env KREEN_DEMO="$WORK" --env KREEN_DEMO_SCENE="$SCENE" "$APP"
[ -f "$WORK/frames/list.txt" ] || { echo "The demo did not finish; nothing was changed."; exit 1; }

if [ -n "$SCENE" ]; then
    mkdir -p build
    ffmpeg -v error -f concat -safe 0 -i "$WORK/frames/list.txt" \
        -vf "fps=30,scale=800:-2:flags=lanczos" -c:v libx264 -crf 20 -pix_fmt yuv420p -movflags +faststart \
        -y "build/$SCENE.mp4"
    echo "Done: build/$SCENE.mp4"
    exit 0
fi

ffmpeg -v error -f concat -safe 0 -i "$WORK/frames/list.txt" \
    -vf "fps=12,scale=600:-1:flags=lanczos,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" \
    -y "$WORK/demo.gif"
mv "$WORK/demo.gif" Resources/demo.gif
echo "Done: Resources/demo.gif"
