#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="$SCRIPT_DIR/MacZen.app"
SRC_FILE="$SCRIPT_DIR/MacZen.swift"

pkill -x MacZen || true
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

echo "Đang biên dịch MacZen (Swift native siêu nhẹ)..."
compile_swift "$SRC_FILE" "$APP_NAME/Contents/MacOS/MacZen"

echo "Đang tạo AppIcon.icns Vườn Thiền Zen (Ensō, Sakura & Mùa Thu)..."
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

// Twilight Indigo -> Sakura Rose -> Autumn Amber gradient squircle
let insetRect = CGRect(x: 52, y: 52, width: 920, height: 920)
let bgPath = CGPath(roundedRect: insetRect, cornerWidth: 210, cornerHeight: 210, transform: nil)
ctx.saveGState()
ctx.addPath(bgPath)
ctx.clip()

let cs = CGColorSpaceCreateDeviceRGB()
let bgColors = [
    NSColor(srgbRed: 0.11, green: 0.12, blue: 0.30, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.48, green: 0.22, blue: 0.42, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.78, green: 0.42, blue: 0.28, alpha: 1.0).cgColor
] as CFArray
if let grad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.55, 1.0]) {
    ctx.drawLinearGradient(grad, start: CGPoint(x: 120, y: 940), end: CGPoint(x: 900, y: 80), options: [])
}

let glowColors = [
    NSColor(srgbRed: 0.99, green: 0.80, blue: 0.86, alpha: 0.28).cgColor,
    NSColor(srgbRed: 0.98, green: 0.72, blue: 0.42, alpha: 0.14).cgColor,
    NSColor.clear.cgColor
] as CFArray
if let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0.0, 0.5, 1.0]) {
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 512), startRadius: 0, endCenter: CGPoint(x: 512, y: 512), endRadius: 430, options: [])
}
ctx.restoreGState()

// Subtle outer rim
ctx.addPath(bgPath)
ctx.setStrokeColor(NSColor(srgbRed: 0.99, green: 0.86, blue: 0.88, alpha: 0.32).cgColor)
ctx.setLineWidth(6)
ctx.strokePath()

// Minimalist Zen Enso brush circle (open incomplete ink/light ring)
let cx: CGFloat = 505, cy: CGFloat = 515, r: CGFloat = 245
for pass in 0..<4 {
    let w: CGFloat = pass == 0 ? 44 : (pass == 1 ? 34 : (pass == 2 ? 22 : 12))
    let startA: CGFloat = 0.48 + CGFloat(pass) * 0.04
    let endA: CGFloat = startA + CGFloat.pi * 1.72 - CGFloat(pass) * 0.05
    let path = CGMutablePath()
    path.addArc(center: CGPoint(x: cx, y: cy), radius: r - CGFloat(pass) * 2.5, startAngle: startA, endAngle: endA, clockwise: false)
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setStrokeColor(NSColor.white.withAlphaComponent(pass == 0 ? 0.25 : 0.72).cgColor)
    ctx.setLineWidth(w)
    ctx.setLineCap(.round)
    ctx.strokePath()
    ctx.restoreGState()
}

// Stylized Sakura petal at upper-right gap of Enso
ctx.saveGState()
ctx.translateBy(x: 685, y: 655)
ctx.rotate(by: 0.45)
let petal = CGMutablePath()
petal.move(to: CGPoint(x: 0, y: -56))
petal.addCurve(to: CGPoint(x: 42, y: 38), control1: CGPoint(x: 52, y: -22), control2: CGPoint(x: 56, y: 18))
petal.addLine(to: CGPoint(x: 12, y: 54))
petal.addLine(to: CGPoint(x: 0, y: 32))
petal.addLine(to: CGPoint(x: -12, y: 54))
petal.addLine(to: CGPoint(x: -42, y: 38))
petal.addCurve(to: CGPoint(x: 0, y: -56), control1: CGPoint(x: -56, y: 18), control2: CGPoint(x: -52, y: -22))
petal.closeSubpath()
ctx.addPath(petal)
ctx.setFillColor(NSColor(srgbRed: 1.0, green: 0.80, blue: 0.88, alpha: 0.98).cgColor)
ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.9).cgColor)
ctx.setLineWidth(6)
ctx.drawPath(using: .fillStroke)
ctx.restoreGState()

// Stylized Autumn Maple leaf silhouette lower-left inside Enso
ctx.saveGState()
ctx.translateBy(x: 470, y: 475)
ctx.rotate(by: -0.25)
let leaf = CGMutablePath()
leaf.move(to: CGPoint(x: 0, y: -92))
leaf.addLine(to: CGPoint(x: -6, y: -56))
leaf.addLine(to: CGPoint(x: -54, y: -62))
leaf.addLine(to: CGPoint(x: -38, y: -32))
leaf.addLine(to: CGPoint(x: -96, y: 10))
leaf.addLine(to: CGPoint(x: -46, y: 24))
leaf.addLine(to: CGPoint(x: -64, y: 74))
leaf.addLine(to: CGPoint(x: -22, y: 52))
leaf.addLine(to: CGPoint(x: 0, y: 112))
leaf.addLine(to: CGPoint(x: 22, y: 52))
leaf.addLine(to: CGPoint(x: 64, y: 74))
leaf.addLine(to: CGPoint(x: 46, y: 24))
leaf.addLine(to: CGPoint(x: 96, y: 10))
leaf.addLine(to: CGPoint(x: 38, y: -32))
leaf.addLine(to: CGPoint(x: 54, y: -62))
leaf.addLine(to: CGPoint(x: 6, y: -56))
leaf.closeSubpath()
ctx.addPath(leaf)
ctx.setFillColor(NSColor(srgbRed: 0.98, green: 0.62, blue: 0.24, alpha: 0.95).cgColor)
ctx.setStrokeColor(NSColor(srgbRed: 1.0, green: 0.92, blue: 0.72, alpha: 0.85).cgColor)
ctx.setLineWidth(6)
ctx.setLineJoin(.round)
ctx.drawPath(using: .fillStroke)
ctx.restoreGState()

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
    <string>MacZen</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.maczen</string>
    <key>CFBundleName</key>
    <string>MacZen</string>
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
