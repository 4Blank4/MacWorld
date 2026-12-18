#!/bin/bash
set -e

APP_NAME="MacForest.app"
pkill -x MacForest || true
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

echo "Đang biên dịch MacForest (Swift native tối ưu)..."
compile_swift "MacForest.swift" "$APP_NAME/Contents/MacOS/MacForest"

echo "Đang tạo AppIcon.icns Rừng Đêm & Đom Đóm..."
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

// macOS squircle-like rounded night forest background
let insetRect = CGRect(x: 52, y: 52, width: 920, height: 920)
let bgPath = CGPath(roundedRect: insetRect, cornerWidth: 210, cornerHeight: 210, transform: nil)
ctx.saveGState()
ctx.addPath(bgPath)
ctx.clip()

let cs = CGColorSpaceCreateDeviceRGB()
let bgColors = [
    NSColor(srgbRed: 0.02, green: 0.05, blue: 0.14, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.03, green: 0.16, blue: 0.22, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.04, green: 0.25, blue: 0.22, alpha: 1.0).cgColor
] as CFArray
if let grad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.52, 1.0]) {
    ctx.drawLinearGradient(grad, start: CGPoint(x: 512, y: 972), end: CGPoint(x: 512, y: 52), options: [])
}

// Soft mystical emerald-gold halo in center
let glowColors = [
    NSColor(srgbRed: 0.16, green: 0.85, blue: 0.64, alpha: 0.22).cgColor,
    NSColor(srgbRed: 0.99, green: 0.88, blue: 0.28, alpha: 0.10).cgColor,
    NSColor(srgbRed: 0.04, green: 0.25, blue: 0.22, alpha: 0.0).cgColor
] as CFArray
if let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0.0, 0.45, 1.0]) {
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 512), startRadius: 0, endCenter: CGPoint(x: 512, y: 512), endRadius: 420, options: [])
}
ctx.restoreGState()

// Subtle inner rim stroke
ctx.addPath(bgPath)
ctx.setStrokeColor(NSColor(srgbRed: 0.42, green: 0.96, blue: 0.78, alpha: 0.24).cgColor)
ctx.setLineWidth(6)
ctx.strokePath()

// Minimalist crescent moon silhouette stroke
let moonPath = CGMutablePath()
moonPath.move(to: CGPoint(x: 590, y: 745))
moonPath.addCurve(
    to: CGPoint(x: 590, y: 275),
    control1: CGPoint(x: 280, y: 710),
    control2: CGPoint(x: 280, y: 310)
)
moonPath.addCurve(
    to: CGPoint(x: 590, y: 745),
    control1: CGPoint(x: 425, y: 375),
    control2: CGPoint(x: 425, y: 645)
)

// Graceful minimalist forest leaf curve nestling inside
let leafPath = CGMutablePath()
leafPath.move(to: CGPoint(x: 460, y: 375))
leafPath.addCurve(
    to: CGPoint(x: 735, y: 605),
    control1: CGPoint(x: 495, y: 540),
    control2: CGPoint(x: 610, y: 615)
)
leafPath.addCurve(
    to: CGPoint(x: 460, y: 375),
    control1: CGPoint(x: 705, y: 455),
    control2: CGPoint(x: 585, y: 370)
)
let veinPath = CGMutablePath()
veinPath.move(to: CGPoint(x: 460, y: 375))
veinPath.addQuadCurve(to: CGPoint(x: 675, y: 555), control: CGPoint(x: 575, y: 465))

let combined = CGMutablePath()
combined.addPath(moonPath)
combined.addPath(leafPath)

ctx.saveGState()
let stroked = combined.copy(strokingWithWidth: 34, lineCap: .round, lineJoin: .round, miterLimit: 4)
ctx.addPath(stroked)
ctx.clip()
let lineGradColors = [
    NSColor(srgbRed: 0.99, green: 0.88, blue: 0.30, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.37, green: 0.92, blue: 0.83, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.20, green: 0.83, blue: 0.60, alpha: 1.0).cgColor
] as CFArray
if let lGrad = CGGradient(colorsSpace: cs, colors: lineGradColors, locations: [0.0, 0.5, 1.0]) {
    ctx.drawLinearGradient(lGrad, start: CGPoint(x: 320, y: 740), end: CGPoint(x: 740, y: 320), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}
ctx.restoreGState()

ctx.addPath(veinPath)
ctx.setStrokeColor(NSColor(srgbRed: 0.45, green: 0.96, blue: 0.82, alpha: 0.78).cgColor)
ctx.setLineWidth(14)
ctx.setLineCap(.round)
ctx.strokePath()

// Glowing firefly orbs (warm gold + emerald cyan)
func drawFireflyOrb(center: CGPoint, radius: CGFloat, outer: NSColor, inner: NSColor) {
    let orbColors = [
        inner.cgColor,
        outer.withAlphaComponent(0.65).cgColor,
        outer.withAlphaComponent(0.0).cgColor
    ] as CFArray
    if let oGrad = CGGradient(colorsSpace: cs, colors: orbColors, locations: [0.0, 0.38, 1.0]) {
        ctx.drawRadialGradient(oGrad, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius * 3.0, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
    ctx.setFillColor(inner.cgColor)
    ctx.fillEllipse(in: CGRect(x: center.x - radius * 0.65, y: center.y - radius * 0.65, width: radius * 1.3, height: radius * 1.3))
}

drawFireflyOrb(
    center: CGPoint(x: 685, y: 705),
    radius: 30,
    outer: NSColor(srgbRed: 0.99, green: 0.88, blue: 0.28, alpha: 1.0),
    inner: NSColor(srgbRed: 1.0, green: 0.99, blue: 0.84, alpha: 1.0)
)
drawFireflyOrb(
    center: CGPoint(x: 765, y: 420),
    radius: 22,
    outer: NSColor(srgbRed: 0.38, green: 0.94, blue: 0.86, alpha: 1.0),
    inner: NSColor(srgbRed: 0.90, green: 1.0, blue: 0.98, alpha: 1.0)
)
drawFireflyOrb(
    center: CGPoint(x: 280, y: 290),
    radius: 16,
    outer: NSColor(srgbRed: 0.99, green: 0.88, blue: 0.28, alpha: 1.0),
    inner: NSColor(srgbRed: 1.0, green: 0.98, blue: 0.82, alpha: 1.0)
)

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
    <string>MacForest</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.macforest</string>
    <key>CFBundleName</key>
    <string>MacForest</string>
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

echo "Biên dịch xong! Đang mở $APP_NAME..."
open "$APP_NAME"
