#!/bin/bash
# Builds Noctuary.app from the Swift package — no Xcode required, just Command Line Tools.
set -e
cd "$(dirname "$0")"

APP="Noctuary.app"
BUNDLE_ID="io.movmint.noctuary"

echo "▸ Compiling (release)…"
swift build -c release

BIN="$(swift build -c release --show-bin-path)/Noctuary"
if [ ! -f "$BIN" ]; then echo "✗ build produced no binary at $BIN"; exit 1; fi

echo "▸ Assembling $APP…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Statues"
cp "$BIN" "$APP/Contents/MacOS/Noctuary"
cp Resources/Statues/*.jpg "$APP/Contents/Resources/Statues/"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Noctuary</string>
  <key>CFBundleDisplayName</key><string>Noctuary</string>
  <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleExecutable</key><string>Noctuary</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST

echo "▸ Ad-hoc signing…"
codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || echo "  (codesign skipped)"

echo "✓ Built $(pwd)/$APP"
echo "  Run it:   open \"$APP\"     (or double-click in Finder)"
echo "  Quit it:  click the ❦ in the menu bar → Quit"
