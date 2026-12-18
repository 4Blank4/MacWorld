#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="$SCRIPT_DIR/MacCircuit.app"
SRC_FILE="$SCRIPT_DIR/MacCircuit.swift"

pkill -x MacCircuit || true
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

echo "Đang biên dịch MacCircuit (Swift native siêu nhẹ)..."
compile_swift "$SRC_FILE" "$APP_NAME/Contents/MacOS/MacCircuit"

echo "Đang tạo AppIcon.icns Mạch Dữ Liệu Số..."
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

// Deep dark navy PCB background #060D1A -> #0B192E
let insetRect = CGRect(x: 52, y: 52, width: 920, height: 920)
let bgPath = CGPath(roundedRect: insetRect, cornerWidth: 210, cornerHeight: 210, transform: nil)
ctx.saveGState()
ctx.addPath(bgPath)
ctx.clip()

let cs = CGColorSpaceCreateDeviceRGB()
let bgColors = [
    NSColor(srgbRed: 0.024, green: 0.051, blue: 0.102, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.043, green: 0.098, blue: 0.180, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.020, green: 0.045, blue: 0.095, alpha: 1.0).cgColor
] as CFArray
if let grad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.5, 1.0]) {
    ctx.drawLinearGradient(grad, start: CGPoint(x: 100, y: 940), end: CGPoint(x: 920, y: 80), options: [])
}

// Soft cyber-cyan radial halo behind central microchip
let glowColors = [
    NSColor(srgbRed: 0.13, green: 0.83, blue: 0.93, alpha: 0.28).cgColor,
    NSColor(srgbRed: 0.22, green: 0.74, blue: 0.97, alpha: 0.10).cgColor,
    NSColor.clear.cgColor
] as CFArray
if let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0.0, 0.5, 1.0]) {
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 512), startRadius: 0, endCenter: CGPoint(x: 512, y: 512), endRadius: 380, options: [])
}
ctx.restoreGState()

// Subtle outer border
ctx.addPath(bgPath)
ctx.setStrokeColor(NSColor(srgbRed: 0.13, green: 0.83, blue: 0.93, alpha: 0.34).cgColor)
ctx.setLineWidth(6)
ctx.strokePath()

let cyanBright = NSColor(srgbRed: 0.13, green: 0.83, blue: 0.93, alpha: 1.0).cgColor
let cyanSoft = NSColor(srgbRed: 0.22, green: 0.74, blue: 0.97, alpha: 0.82).cgColor

// Minimalist 45-degree PCB traces radiating from central chip
func drawPinTrace(_ pts: [CGPoint], nodeAtEnd: Bool = true) {
    guard pts.count >= 2 else { return }
    ctx.beginPath()
    ctx.move(to: pts[0])
    for i in 1..<pts.count { ctx.addLine(to: pts[i]) }
    ctx.setStrokeColor(cyanSoft)
    ctx.setLineWidth(20)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.strokePath()
    if nodeAtEnd, let end = pts.last {
        ctx.setFillColor(NSColor(srgbRed: 0.04, green: 0.09, blue: 0.18, alpha: 1.0).cgColor)
        ctx.fillEllipse(in: CGRect(x: end.x - 22, y: end.y - 22, width: 44, height: 44))
        ctx.setStrokeColor(cyanBright)
        ctx.setLineWidth(12)
        ctx.strokeEllipse(in: CGRect(x: end.x - 22, y: end.y - 22, width: 44, height: 44))
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fillEllipse(in: CGRect(x: end.x - 8, y: end.y - 8, width: 16, height: 16))
    }
}

// Left traces (straight + 45 deg bends)
drawPinTrace([CGPoint(x: 342, y: 590), CGPoint(x: 245, y: 590), CGPoint(x: 185, y: 650)])
drawPinTrace([CGPoint(x: 342, y: 512), CGPoint(x: 180, y: 512)])
drawPinTrace([CGPoint(x: 342, y: 434), CGPoint(x: 245, y: 434), CGPoint(x: 185, y: 374)])

// Right traces
drawPinTrace([CGPoint(x: 682, y: 590), CGPoint(x: 779, y: 590), CGPoint(x: 839, y: 650)])
drawPinTrace([CGPoint(x: 682, y: 512), CGPoint(x: 844, y: 512)])
drawPinTrace([CGPoint(x: 682, y: 434), CGPoint(x: 779, y: 434), CGPoint(x: 839, y: 374)])

// Top traces
drawPinTrace([CGPoint(x: 434, y: 682), CGPoint(x: 434, y: 779), CGPoint(x: 374, y: 839)])
drawPinTrace([CGPoint(x: 512, y: 682), CGPoint(x: 512, y: 844)])
drawPinTrace([CGPoint(x: 590, y: 682), CGPoint(x: 590, y: 779), CGPoint(x: 650, y: 839)])

// Bottom traces
drawPinTrace([CGPoint(x: 434, y: 342), CGPoint(x: 434, y: 245), CGPoint(x: 374, y: 185)])
drawPinTrace([CGPoint(x: 512, y: 342), CGPoint(x: 512, y: 180)])
drawPinTrace([CGPoint(x: 590, y: 342), CGPoint(x: 590, y: 245), CGPoint(x: 650, y: 185)])

// Central square microprocessor IC housing
let chipRect = CGRect(x: 342, y: 342, width: 340, height: 340)
let chipPath = CGPath(roundedRect: chipRect, cornerWidth: 44, cornerHeight: 44, transform: nil)
ctx.setFillColor(NSColor(srgbRed: 0.05, green: 0.11, blue: 0.22, alpha: 0.98).cgColor)
ctx.addPath(chipPath)
ctx.fillPath()

ctx.addPath(chipPath)
ctx.setStrokeColor(cyanBright)
ctx.setLineWidth(22)
ctx.strokePath()

// Inner geometric circuit core + glowing cyan node
let innerRect = CGRect(x: 418, y: 418, width: 188, height: 188)
let innerPath = CGPath(roundedRect: innerRect, cornerWidth: 24, cornerHeight: 24, transform: nil)
ctx.addPath(innerPath)
ctx.setStrokeColor(NSColor(srgbRed: 0.56, green: 0.93, blue: 1.0, alpha: 0.72).cgColor)
ctx.setLineWidth(12)
ctx.strokePath()

// Glowing cyan core
if let cg = CGGradient(colorsSpace: cs, colors: [
    NSColor.white.cgColor,
    cyanBright,
    NSColor.clear.cgColor
] as CFArray, locations: [0.0, 0.4, 1.0]) {
    ctx.drawRadialGradient(cg, startCenter: CGPoint(x: 512, y: 512), startRadius: 0, endCenter: CGPoint(x: 512, y: 512), endRadius: 72, options: [])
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
    <string>MacCircuit</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.maccircuit</string>
    <key>CFBundleName</key>
    <string>MacCircuit</string>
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
