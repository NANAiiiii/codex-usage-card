#!/bin/bash
set -eu
cd "$(dirname "$0")"
[[ $(uname -s) == Darwin ]] || { echo '仅支持 macOS' >&2; exit 1; }
d="build/Codex 增强.app/Contents"
mkdir -p "$d/MacOS" "$d/Resources"
swiftc -module-cache-path "$TMPDIR/companion-swift" DockSlot.swift -o build/DockSlot
codesign --force --sign - build/DockSlot
build/DockSlot test
swiftc -module-cache-path "$TMPDIR/companion-swift" Launcher.swift -o "$d/MacOS/Launcher"
tmp=$(mktemp -d)
mkdir "$tmp/Companion.iconset"
swift -module-cache-path "$TMPDIR/companion-swift" Icon.swift "$tmp/icon.png"
for n in 16 32 128 256 512; do
  sips -z "$n" "$n" "$tmp/icon.png" --out "$tmp/Companion.iconset/icon_${n}x${n}.png" >/dev/null
  sips -z "$((n*2))" "$((n*2))" "$tmp/icon.png" --out "$tmp/Companion.iconset/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$tmp/Companion.iconset" -o "$d/Resources/Companion.icns"
cat > "$d/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.codex.companion.launcher</string>
<key>CFBundleName</key><string>Codex 增强</string>
<key>CFBundleExecutable</key><string>Launcher</string>
<key>CFBundleIconFile</key><string>Companion.icns</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>2</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "build/Codex 增强.app"
codesign --verify --strict "build/Codex 增强.app"
