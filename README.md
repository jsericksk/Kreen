<p align="center">
  <img src="Resources/icon.png" width="128" alt="Kreen icon">
</p>
<h1 align="center">Kreen</h1>

A macOS app to take screenshots, record the screen, mirror it and send files to an Android phone, over USB or Wi-Fi.

<p align="center">
  <img src="Resources/demo.gif" width="420" alt="Kreen demo">
</p>

## Features

- Screenshot (⌘S)
- Screen recording (⌘R) and mirroring (⌘E)
- Drag and drop, or click to choose, files to send to the phone's `Download` folder, with progress, time left and a cancel button; APKs are installed
- Paired phones reconnect by themselves; if the adb server gets stuck, Kreen restarts it
- Wi-Fi pairing with a QR code or a pairing code
- Optional preview right after a screenshot or recording
- List of saved screenshots and videos; move them to the Trash one by one or in selection mode (⌘⌫)
- English, Portuguese and Spanish

## Requirements

- macOS 14 or newer
- Apple's Command Line Tools (Xcode is not needed)
- `adb` (comes with Android Studio)
- Optional: `brew install scrcpy`, for recording with audio and no time limit, and for mirroring

Without scrcpy, recordings have no audio and stop after 3 minutes.

## Build and run

```bash
./build.sh && open build/Kreen.app
```

## Pairing with a QR code

Click the Wi-Fi button, then on the phone open Developer options → Wireless debugging → Pair device with QR code and scan it. The Mac and the phone must be on the same network, and macOS may ask for Local Network access.

## Where files go

Screenshots and videos are saved to `~/Pictures/Kreen`. The folder and the language can be changed in Settings (⌘,).

## Project layout

```
Sources/Kreen/
  App/         Entry point and app lifecycle
  Models/      Plain data types and the translation helper
  Services/    adb, scrcpy, recording and network discovery
  ViewModels/  AppModel: the app's state and actions
  Views/       SwiftUI screens and reusable components
  Demo/        Scripted tour for the GIF above, left out of normal builds
```

Views talk to `AppModel`, and `AppModel` talks to the services. Models know about neither.

Code comments and documentation are written in English. Texts shown to the user use `tr(english, portuguese, spanish)`.

## Demo GIF

The GIF is recorded from the app itself, with an invented phone and files. To replace it after a visible change (needs `ffmpeg`; the window takes focus for about 40 seconds):

```bash
./scripts/make_demo.sh
```

## Icon

`Resources/AppIcon.icns`, and the `icon.png` shown above, come from `scripts/make_icon.swift`:

```bash
mkdir -p build/AppIcon.iconset && swift scripts/make_icon.swift build/AppIcon.iconset && iconutil -c icns build/AppIcon.iconset -o Resources/AppIcon.icns
sips -s format png -z 256 256 Resources/AppIcon.icns --out Resources/icon.png
```

## Contributing

Kreen is a personal project, built to solve a pain of my own. Ideas and bug reports are welcome: please open an issue. Pull requests are not accepted, because I want to keep the direction of the app and the code in one place.
