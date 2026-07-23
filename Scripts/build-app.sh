#!/bin/zsh

set -euo pipefail

SCRIPT_DIR=${0:A:h}
PROJECT_DIR=${SCRIPT_DIR:h}
APP_DIR="$PROJECT_DIR/build/FKCommdX.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
INTERMEDIATES_DIR="$PROJECT_DIR/build/intermediates"

mkdir -p "$MACOS_DIR" "$INTERMEDIATES_DIR"

SOURCES=("$PROJECT_DIR"/FKCommdX/*.swift)

for BUILD_ARCH in arm64 x86_64; do
  xcrun swiftc \
    -O \
    -whole-module-optimization \
    -target "$BUILD_ARCH-apple-macos11.0" \
    -framework AppKit \
    -framework ApplicationServices \
    -framework ServiceManagement \
    "${SOURCES[@]}" \
    -o "$INTERMEDIATES_DIR/FKCommdX-$BUILD_ARCH"
done

xcrun lipo -create \
  "$INTERMEDIATES_DIR/FKCommdX-arm64" \
  "$INTERMEDIATES_DIR/FKCommdX-x86_64" \
  -output "$MACOS_DIR/FKCommdX"

cp "$PROJECT_DIR/FKCommdX/Info.plist" "$CONTENTS_DIR/Info.plist"
codesign --force --sign - "$APP_DIR"

echo "$APP_DIR"
