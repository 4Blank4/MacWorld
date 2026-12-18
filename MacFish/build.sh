#!/bin/bash
set -e

APP_NAME="MacFish.app"
pkill -x MacFish || true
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

echo "Đang biên dịch MacFish (Swift native tối ưu)..."
compile_swift "MacFish.swift" "$APP_NAME/Contents/MacOS/MacFish"

echo "Đang tạo AppIcon.icns tối giản..."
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

// macOS squircle-like rounded background
let insetRect = CGRect(x: 52, y: 52, width: 920, height: 920)
let bgPath = CGPath(roundedRect: insetRect, cornerWidth: 210, cornerHeight: 210, transform: nil)
ctx.saveGState()
ctx.addPath(bgPath)
ctx.clip()

let cs = CGColorSpaceCreateDeviceRGB()
let bgColors = [
    NSColor(srgbRed: 0.02, green: 0.09, blue: 0.18, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.05, green: 0.21, blue: 0.34, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.06, green: 0.30, blue: 0.42, alpha: 1.0).cgColor
] as CFArray
if let grad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.55, 1.0]) {
    ctx.drawLinearGradient(grad, start: CGPoint(x: 512, y: 52), end: CGPoint(x: 512, y: 972), options: [])
}

// Subtle glowing cyan ambient halo in center
let glowColors = [
    NSColor(srgbRed: 0.18, green: 0.83, blue: 0.75, alpha: 0.24).cgColor,
    NSColor(srgbRed: 0.18, green: 0.83, blue: 0.75, alpha: 0.0).cgColor
] as CFArray
if let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0.0, 1.0]) {
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 512), startRadius: 0, endCenter: CGPoint(x: 512, y: 512), endRadius: 380, options: [])
}
ctx.restoreGState()

// Subtle inner rim stroke
ctx.addPath(bgPath)
ctx.setStrokeColor(NSColor(srgbRed: 0.6, green: 0.96, blue: 0.92, alpha: 0.22).cgColor)
ctx.setLineWidth(6)
ctx.strokePath()

// Minimalist line-art fish with coral-to-cyan gradient stroke
let fishPath = CGMutablePath()
// Upper arch: tail top -> nose
fishPath.move(to: CGPoint(x: 225, y: 660))
fishPath.addCurve(to: CGPoint(x: 805, y: 512), control1: CGPoint(x: 380, y: 510), control2: CGPoint(x: 590, y: 745))
// Lower belly: nose -> tail bottom
fishPath.addCurve(to: CGPoint(x: 225, y: 364), control1: CGPoint(x: 590, y: 279), control2: CGPoint(x: 380, y: 514))
// Tail curve connecting bottom to top
fishPath.addCurve(to: CGPoint(x: 225, y: 660), control1: CGPoint(x: 300, y: 452), control2: CGPoint(x: 300, y: 572))

// Dorsal fin curve
let finPath = CGMutablePath()
finPath.move(to: CGPoint(x: 455, y: 626))
finPath.addCurve(to: CGPoint(x: 585, y: 682), control1: CGPoint(x: 485, y: 695), control2: CGPoint(x: 545, y: 705))

let strokeCombined = CGMutablePath()
strokeCombined.addPath(fishPath)
strokeCombined.addPath(finPath)

ctx.saveGState()
let stroked = strokeCombined.copy(strokingWithWidth: 46, lineCap: .round, lineJoin: .round, miterLimit: 4)
ctx.addPath(stroked)
ctx.clip()
let fishColors = [
    NSColor(srgbRed: 1.0, green: 0.42, blue: 0.24, alpha: 1.0).cgColor,
    NSColor(srgbRed: 1.0, green: 0.68, blue: 0.22, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.18, green: 0.90, blue: 0.84, alpha: 1.0).cgColor
] as CFArray
if let fGrad = CGGradient(colorsSpace: cs, colors: fishColors, locations: [0.0, 0.5, 1.0]) {
    ctx.drawLinearGradient(fGrad, start: CGPoint(x: 220, y: 420), end: CGPoint(x: 810, y: 600), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}
ctx.restoreGState()

// Bright cyan eye dot
ctx.setFillColor(NSColor(srgbRed: 0.60, green: 0.98, blue: 0.94, alpha: 1.0).cgColor)
ctx.fillEllipse(in: CGRect(x: 642, y: 502, width: 48, height: 48))

// Two small glowing bubbles
ctx.setStrokeColor(NSColor(srgbRed: 0.60, green: 0.96, blue: 0.95, alpha: 0.78).cgColor)
ctx.setLineWidth(10)
ctx.strokeEllipse(in: CGRect(x: 760, y: 650, width: 44, height: 44))
ctx.setLineWidth(8)
ctx.strokeEllipse(in: CGRect(x: 812, y: 735, width: 28, height: 28))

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
    <string>MacFish</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.macfish</string>
    <key>CFBundleName</key>
    <string>MacFish</string>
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
