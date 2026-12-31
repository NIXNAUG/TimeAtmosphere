#!/bin/bash
# 生成 dist/TimeAtmosphere-mac.dmg，只用 macOS 命令行工具
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
app="$work/dmg/TimeAtmosphere.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$work/i.iconset" dist
pids=()
for arch in arm64 x86_64; do
  swiftc -O -target $arch-apple-macos13.0 -runtime-compatibility-version none mac/main.swift -o "$work/$arch" & pids+=($!)
done
swiftc mac/icon.swift -o "$work/icon" & pids+=($!)
for p in "${pids[@]}"; do wait "$p"; done
lipo -create "$work/arm64" "$work/x86_64" -output "$app/Contents/MacOS/TimeAtmosphere"
cp -R windows/web "$app/Contents/Resources/web"
for n in 16 32 128 256 512; do
  "$work/icon" assets/icon.png "$work/i.iconset/icon_${n}x${n}.png" $n
  "$work/icon" assets/icon.png "$work/i.iconset/icon_${n}x${n}@2x.png" $((n * 2))
done
iconutil -c icns "$work/i.iconset" -o "$app/Contents/Resources/icon.icns"
cat > "$app/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.example.timeatmosphere.mac</string>
<key>CFBundleName</key><string>TimeAtmosphere</string>
<key>CFBundleExecutable</key><string>TimeAtmosphere</string>
<key>CFBundleIconFile</key><string>icon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>27.1</string>
<key>CFBundleVersion</key><string>4</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
codesign --force --sign - "$app"
ln -s /Applications "$work/dmg/Applications"
hdiutil create -volname TimeAtmosphere -srcfolder "$work/dmg" -format UDZO -ov dist/TimeAtmosphere-mac.dmg
