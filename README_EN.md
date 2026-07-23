# FKCommdX

English | [简体中文](README.md)

[![CI](https://github.com/Eleven-CZ/FKCommdX/actions/workflows/ci.yml/badge.svg)](https://github.com/Eleven-CZ/FKCommdX/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Eleven-CZ/FKCommdX)](https://github.com/Eleven-CZ/FKCommdX/releases/latest)
[![License](https://img.shields.io/github/license/Eleven-CZ/FKCommdX)](LICENSE)

FKCommdX is a lightweight, native macOS menu bar utility that brings Windows-style file cut and paste shortcuts to Finder.

Select files or folders in Finder, press `Command + X`, open the destination folder, and press `Command + V` to move the selected items there.

## Features

- `Command + X` / `Command + V` for Finder files and folders
- Uses Finder's native “Move Item Here” command for moves, conflicts, and errors
- Menu bar only, with no Dock icon or main window
- One-click shortcut enable/disable control
- Launch at login support
- Automatically cancels a pending cut after a normal copy, an `Esc` press, or a clipboard change
- Universal Apple Silicon and Intel support
- Built exclusively with public macOS APIs

## Requirements

- macOS 11 Big Sur or later
- Accessibility permission for observing and translating Finder shortcuts

## Download and Install

1. Download the latest `FKCommdX-*-universal.zip` from [Releases](https://github.com/Eleven-CZ/FKCommdX/releases/latest).
2. Extract it and move `FKCommdX.app` to `/Applications`.
3. On first launch, right-click the app and choose **Open**.
4. Follow the prompt to enable FKCommdX under **System Settings → Privacy & Security → Accessibility**.

> Public builds are currently ad-hoc signed and are not notarized with an Apple Developer ID. macOS may display an unidentified developer warning. After updating the app, if the menu bar shows an exclamation mark, remove the old FKCommdX entry from Accessibility settings, then add and enable `/Applications/FKCommdX.app` again.

## Usage

1. Select one or more files or folders in Finder.
2. Press `Command + X`. The menu bar displays the number of pending items.
3. Open the destination folder in Finder.
4. Press `Command + V` to move the items.

Any of the following cancels the pending cut:

- Pressing `Command + C`
- Pressing `Command + X` in another app
- Pressing `Esc`
- Replacing the system clipboard contents

Click the scissors icon in the menu bar to enable or disable the feature and configure **Launch at Login**. FKCommdX uses `SMAppService` on macOS 13 and later, with a per-user `~/Library/LaunchAgents` fallback on macOS 11–12.

## How It Works

FKCommdX uses public system APIs:

- `CGEventTap` observes keyboard events in Finder
- Accessibility APIs distinguish Finder's file view from text fields
- `NSPasteboard` confirms that Finder copied file items
- `CGEvent` translates paste into Finder's native `Command + Option + V`
- `NSStatusItem` provides menu bar status and controls
- `SMAppService` manages launch at login on macOS 13 and later

Finder performs the actual move, preserving native conflict handling, cross-volume moves, and error dialogs.

macOS does not expose a public API for rendering pending cut items with Windows-style translucency, so FKCommdX shows the pending item count in the menu bar instead.

## Build from Source

### Xcode

Open `FKCommdX.xcodeproj`, select the `FKCommdX` scheme, and Run or Archive.

### Command Line Tools

```bash
chmod +x Scripts/build-app.sh
./Scripts/build-app.sh
open build/FKCommdX.app
```

The script creates an ad-hoc signed universal app at `build/FKCommdX.app` for both Apple Silicon and Intel Macs.

## Automated Builds and Releases

GitHub Actions builds and verifies the app on every push and pull request.

Pushing a `v*` version tag automatically:

1. Writes the tag version to the app's `Info.plist`
2. Builds a universal Apple Silicon + Intel app
3. Verifies architectures and code signing
4. Generates a ZIP archive and SHA-256 checksum
5. Creates a GitHub Release and uploads the artifacts

Example release:

```bash
git tag v1.0.1
git push origin v1.0.1
```

The Release workflow can also be started manually from GitHub Actions with a version tag input.

## Contributing

Issues and pull requests are welcome. Before submitting a change, run at least:

```bash
./Scripts/build-app.sh
codesign --verify --deep --strict build/FKCommdX.app
lipo -info build/FKCommdX.app/Contents/MacOS/FKCommdX
```

## License

[MIT License](LICENSE)

