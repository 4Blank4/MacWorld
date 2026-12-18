#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="$SCRIPT_DIR/MacRealm.app"
SRC_FILE="$SCRIPT_DIR/MacRealm.swift"

pkill -x MacRealm || true
sleep 0.3

rm -rf "$APP_NAME"
mkdir -p "$APP_NAME/Contents/MacOS"
mkdir -p "$APP_NAME/Contents/Resources"

BUILD_LOG=$(mktemp)
EMPTY_MM=$(mktemp)
VFS_FILE=$(mktemp)
ICON_TMP=$(mktemp -d)
cleanup() {
    rm -f "$BUILD_LOG" "$EMPTY_MM" "$VFS_FILE"
    rm -rf "$ICON_TMP"
}
trap cleanup EXIT

prepare_vfs() {
    cat > "$VFS_FILE" << EOF
{
  "version": 0,
  "roots": [
    {
      "type": "directory",
      "name": "/Library/Developer/CommandLineTools/usr/include/swift",
      "contents": [
        {
          "type": "file",
          "name": "module.modulemap",
          "external-contents": "$EMPTY_MM"
        }
      ]
    }
  ]
}
EOF
}

compile_swift() {
    local src="$1"
    local out="$2"
    if ! swiftc -O "$src" -o "$out" -framework Cocoa 2>"$BUILD_LOG"; then
        if grep -q "redefinition of module 'SwiftBridging'" "$BUILD_LOG"; then
            echo "Phát hiện xung đột SwiftBridging trong Command Line Tools, đang biên dịch bằng fallback -vfsoverlay..."
            prepare_vfs
            swiftc -O -vfsoverlay "$VFS_FILE" "$src" -o "$out" -framework Cocoa
        else
            cat "$BUILD_LOG" >&2
            exit 1
        fi
    fi
}

echo "Đang biên dịch MacRealm (Swift native 16-bit Pixel Realm)..."
compile_swift "$SRC_FILE" "$APP_NAME/Contents/MacOS/MacRealm"

echo "Đang tạo AppIcon.icns Vương Quốc Pixel 16-bit..."
cat > "$ICON_TMP/gen_icon.swift" << 'EOF'
import Cocoa

let outPath = CommandLine.arguments[1]
let size: CGFloat = 1024
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(size),
    pixelsHigh: Int(size),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext

// Twilight Indigo Sunset Pixel Backdrop
let insetRect = CGRect(x: 52, y: 52, width: 920, height: 920)
let bgPath = CGPath(roundedRect: insetRect, cornerWidth: 210, cornerHeight: 210, transform: nil)
ctx.saveGState()
ctx.addPath(bgPath)
ctx.clip()

let cs = CGColorSpaceCreateDeviceRGB()
let bgColors = [
    NSColor(srgbRed: 0.12, green: 0.09, blue: 0.28, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.28, green: 0.16, blue: 0.42, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.56, green: 0.24, blue: 0.36, alpha: 1.0).cgColor
] as CFArray
if let grad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.55, 1.0]) {
    ctx.drawLinearGradient(grad, start: CGPoint(x: 200, y: 940), end: CGPoint(x: 820, y: 80), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

let glowColors = [
    NSColor(srgbRed: 0.99, green: 0.80, blue: 0.32, alpha: 0.24).cgColor,
    NSColor(srgbRed: 0.45, green: 0.88, blue: 0.55, alpha: 0.12).cgColor,
    NSColor.clear.cgColor
] as CFArray
if let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0.0, 0.5, 1.0]) {
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 512), startRadius: 0, endCenter: CGPoint(x: 512, y: 512), endRadius: 400, options: [])
}
ctx.restoreGState()

ctx.addPath(bgPath)
ctx.setStrokeColor(NSColor(srgbRed: 0.99, green: 0.84, blue: 0.42, alpha: 0.35).cgColor)
ctx.setLineWidth(6)
ctx.strokePath()

// Crisp 16x16 Pixel Matrix Emblem: Golden Crown + Blue Slime on 20x20 grid (nearest-neighbor!)
ctx.setShouldAntialias(false)
ctx.interpolationQuality = .none

let sprite: [String] = [
    "....................",
    "....Y....YY....Y....",
    "....OY..OYYO..YO....",
    "....OYO.OYYO.OYO....",
    "....OYYYOYYYOYYO....",
    "....OYYROYYROYYO....",
    "....OOOOOOOOOOOO....",
    "....................",
    ".......BBBBBB.......",
    ".....BBBBBBBBBB.....",
    "....BBBWWBBBBBBB....",
    "...BBBBWWBBBBBBBB...",
    "..BBBBBBBBBBBBBBBB..",
    "..BBKBBBBBBBBKBBBB..",
    "..BBKBBBBBBBBKBBBB..",
    "..BBBBBBBBBBBBBBBB..",
    "...DDDDDDDDDDDDDD...",
    "....DDDDDDDDDDDD...."
]

let pal: [Character: NSColor] = [
    "Y": NSColor(srgbRed: 1.00, green: 0.86, blue: 0.24, alpha: 1.0),
    "O": NSColor(srgbRed: 0.78, green: 0.48, blue: 0.08, alpha: 1.0),
    "R": NSColor(srgbRed: 0.92, green: 0.24, blue: 0.30, alpha: 1.0),
    "B": NSColor(srgbRed: 0.24, green: 0.78, blue: 0.96, alpha: 1.0),
    "D": NSColor(srgbRed: 0.14, green: 0.52, blue: 0.78, alpha: 1.0),
    "W": NSColor(srgbRed: 0.96, green: 0.99, blue: 1.00, alpha: 1.0),
    "K": NSColor(srgbRed: 0.08, green: 0.12, blue: 0.22, alpha: 1.0)
]

let pxSize: CGFloat = 32
let startX: CGFloat = 512 - (20 * pxSize) / 2
let topY: CGFloat = 512 + (CGFloat(sprite.count) * pxSize) / 2

for (rIdx, row) in sprite.enumerated() {
    for (cIdx, ch) in row.enumerated() {
        guard let col = pal[ch] else { continue }
        ctx.setFillColor(col.cgColor)
        let rx = startX + CGFloat(cIdx) * pxSize
        let ry = topY - CGFloat(rIdx + 1) * pxSize
        ctx.fill(CGRect(x: rx, y: ry, width: pxSize, height: pxSize))
    }
}

NSGraphicsContext.restoreGraphicsState()
let data = rep.representation(using: .png, properties: [:])!
try data.write(to: URL(fileURLWithPath: outPath))
EOF

compile_swift "$ICON_TMP/gen_icon.swift" "$ICON_TMP/gen_icon"
"$ICON_TMP/gen_icon" "$ICON_TMP/base_1024.png"

ICONSET="$ICON_TMP/AppIcon.iconset"
mkdir -p "$ICONSET"
sips -z 16 16     "$ICON_TMP/base_1024.png" --out "$ICONSET/icon_16x16.png" >/dev/null
sips -z 32 32     "$ICON_TMP/base_1024.png" --out "$ICONSET/icon_16x16@2x.png" >/dev/null
sips -z 32 32     "$ICON_TMP/base_1024.png" --out "$ICONSET/icon_32x32.png" >/dev/null
sips -z 64 64     "$ICON_TMP/base_1024.png" --out "$ICONSET/icon_32x32@2x.png" >/dev/null
sips -z 128 128   "$ICON_TMP/base_1024.png" --out "$ICONSET/icon_128x128.png" >/dev/null
sips -z 256 256   "$ICON_TMP/base_1024.png" --out "$ICONSET/icon_128x128@2x.png" >/dev/null
sips -z 256 256   "$ICON_TMP/base_1024.png" --out "$ICONSET/icon_256x256.png" >/dev/null
sips -z 512 512   "$ICON_TMP/base_1024.png" --out "$ICONSET/icon_256x256@2x.png" >/dev/null
sips -z 512 512   "$ICON_TMP/base_1024.png" --out "$ICONSET/icon_512x512.png" >/dev/null
cp "$ICON_TMP/base_1024.png" "$ICONSET/icon_512x512@2x.png"
iconutil -c icns "$ICONSET" -o "$APP_NAME/Contents/Resources/AppIcon.icns"

cat > "$APP_NAME/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>MacRealm</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.macrealm</string>
    <key>CFBundleName</key>
    <string>MacRealm</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>12.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

touch "$APP_NAME"
echo "Biên dịch xong! Đang mở $APP_NAME..."
open "$APP_NAME"
