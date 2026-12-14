#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

VERSION="${VERSION:-0.1.0}"
UNIVERSAL=false
MAKE_ZIP=false

for arg in "$@"; do
    case "$arg" in
        --universal) UNIVERSAL=true ;;
        --zip) MAKE_ZIP=true ;;
        *) echo "Usage: $0 [--universal] [--zip]" >&2; exit 1 ;;
    esac
done

ARCH_FLAGS=()
ARCH_LABEL="$(uname -m)"
if [[ "$UNIVERSAL" == true ]]; then
    ARCH_FLAGS=(--arch arm64 --arch x86_64)
    ARCH_LABEL="universal"
fi

echo "Building AidenBar ${VERSION} (${ARCH_LABEL}, release)..."
swift build -c release "${ARCH_FLAGS[@]}" --product AidenBar

BIN_DIR="$(swift build -c release "${ARCH_FLAGS[@]}" --show-bin-path)"
APP_DIR="$ROOT_DIR/dist/AidenBar.app"

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"

cp "$BIN_DIR/AidenBar" "$APP_DIR/Contents/MacOS/AidenBar"
chmod +x "$APP_DIR/Contents/MacOS/AidenBar"

cat > "$APP_DIR/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>fr</string>
    <key>CFBundleExecutable</key>
    <string>AidenBar</string>
    <key>CFBundleIdentifier</key>
    <string>com.ppaci.aiden-bar</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>AidenBar</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP_DIR" 2>/dev/null || true
echo "Packaged: $APP_DIR"

if [[ "$MAKE_ZIP" == true ]]; then
    ZIP_PATH="$ROOT_DIR/dist/AidenBar-${VERSION}-${ARCH_LABEL}.zip"
    rm -f "$ZIP_PATH"
    ditto -c -k --sequesterRsrc --keepParent "$APP_DIR" "$ZIP_PATH"
    SHA="$(shasum -a 256 "$ZIP_PATH" | awk '{print $1}')"
    echo "Archive:  $ZIP_PATH"
    echo "SHA-256:  $SHA"
fi
