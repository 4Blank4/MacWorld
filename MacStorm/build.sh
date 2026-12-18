#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="$SCRIPT_DIR/MacStorm.app"
SRC_FILE="$SCRIPT_DIR/MacStorm.swift"

pkill -x MacStorm || true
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

echo "Đang biên dịch MacStorm (Swift native siêu nhẹ)..."
compile_swift "$SRC_FILE" "$APP_NAME/Contents/MacOS/MacStorm"

echo "Đang tạo AppIcon.icns Đêm Bão Sét & Biển Mây..."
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

// Deep storm-night gradient #070E1E -> #1E293B
let insetRect = CGRect(x: 52, y: 52, width: 920, height: 920)
let bgPath = CGPath(roundedRect: insetRect, cornerWidth: 210, cornerHeight: 210, transform: nil)
ctx.saveGState()
ctx.addPath(bgPath)
ctx.clip()

let cs = CGColorSpaceCreateDeviceRGB()
let bgColors = [
    NSColor(srgbRed: 0.027, green: 0.055, blue: 0.118, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.075, green: 0.115, blue: 0.195, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.118, green: 0.161, blue: 0.231, alpha: 1.0).cgColor
] as CFArray
if let grad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.55, 1.0]) {
    ctx.drawLinearGradient(grad, start: CGPoint(x: 200, y: 940), end: CGPoint(x: 820, y: 80), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

let glowColors = [
    NSColor(srgbRed: 0.376, green: 0.647, blue: 0.980, alpha: 0.30).cgColor,
    NSColor(srgbRed: 0.220, green: 0.741, blue: 0.973, alpha: 0.12).cgColor,
    NSColor.clear.cgColor
] as CFArray
if let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0.0, 0.5, 1.0]) {
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 490), startRadius: 0, endCenter: CGPoint(x: 512, y: 490), endRadius: 380, options: [])
}
ctx.restoreGState()

ctx.addPath(bgPath)
ctx.setStrokeColor(NSColor(srgbRed: 0.38, green: 0.65, blue: 0.98, alpha: 0.32).cgColor)
ctx.setLineWidth(6)
ctx.strokePath()

// Minimalist storm cloud silhouette in upper center
let cloud = CGMutablePath()
cloud.move(to: CGPoint(x: 290, y: 475))
cloud.addCurve(to: CGPoint(x: 270, y: 635), control1: CGPoint(x: 215, y: 480), control2: CGPoint(x: 205, y: 615))
cloud.addCurve(to: CGPoint(x: 425, y: 745), control1: CGPoint(x: 290, y: 720), control2: CGPoint(x: 365, y: 755))
cloud.addCurve(to: CGPoint(x: 645, y: 720), control1: CGPoint(x: 500, y: 790), control2: CGPoint(x: 610, y: 775))
cloud.addCurve(to: CGPoint(x: 745, y: 545), control1: CGPoint(x: 755, y: 715), control2: CGPoint(x: 810, y: 605))
cloud.addCurve(to: CGPoint(x: 705, y: 475), control1: CGPoint(x: 755, y: 505), control2: CGPoint(x: 735, y: 475))
cloud.closeSubpath()

ctx.saveGState()
ctx.addPath(cloud)
ctx.clip()
if let cg = CGGradient(colorsSpace: cs, colors: [
    NSColor(srgbRed: 0.20, green: 0.28, blue: 0.42, alpha: 0.96).cgColor,
    NSColor(srgbRed: 0.08, green: 0.12, blue: 0.22, alpha: 0.98).cgColor
] as CFArray, locations: [0, 1]) {
    ctx.drawLinearGradient(cg, start: CGPoint(x: 512, y: 760), end: CGPoint(x: 512, y: 470), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}
ctx.restoreGState()

ctx.addPath(cloud)
ctx.setStrokeColor(NSColor(srgbRed: 0.58, green: 0.78, blue: 0.98, alpha: 0.85).cgColor)
ctx.setLineWidth(18)
ctx.setLineJoin(.round)
ctx.strokePath()

// Glowing electric-cyan + crisp white lightning bolt striking downward from cloud
let bolt = CGMutablePath()
bolt.move(to: CGPoint(x: 535, y: 595))
bolt.addLine(to: CGPoint(x: 440, y: 435))
bolt.addLine(to: CGPoint(x: 525, y: 435))
bolt.addLine(to: CGPoint(x: 460, y: 225))
bolt.addLine(to: CGPoint(x: 615, y: 465))
bolt.addLine(to: CGPoint(x: 525, y: 465))
bolt.closeSubpath()

ctx.addPath(bolt)
ctx.setStrokeColor(NSColor(srgbRed: 0.376, green: 0.647, blue: 0.980, alpha: 0.85).cgColor)
ctx.setLineWidth(38)
ctx.setLineJoin(.round)
ctx.strokePath()

ctx.addPath(bolt)
ctx.setFillColor(NSColor(srgbRed: 0.94, green: 0.98, blue: 1.0, alpha: 1.0).cgColor)
ctx.fillPath()

// Subtle slanted rain streaks underneath
ctx.setStrokeColor(NSColor(srgbRed: 0.60, green: 0.82, blue: 1.0, alpha: 0.55).cgColor)
ctx.setLineWidth(12)
ctx.setLineCap(.round)
for rx in [315.0 as CGFloat, 390.0, 660.0] {
    ctx.beginPath()
    ctx.move(to: CGPoint(x: rx, y: 395))
    ctx.addLine(to: CGPoint(x: rx - 28, y: 315))
    ctx.strokePath()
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
    <string>MacStorm</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.macstorm</string>
    <key>CFBundleName</key>
    <string>MacStorm</string>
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
