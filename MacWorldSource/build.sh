#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="$(dirname "$SCRIPT_DIR")"
APP_NAME="$OUT_DIR/MacWorld.app"
SRC_FILE="$SCRIPT_DIR/MacWorld.swift"

pkill -x MacWorld || true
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

echo "Đang biên dịch MacWorld (Swift native siêu nhẹ)..."
compile_swift "$SRC_FILE" "$APP_NAME/Contents/MacOS/MacWorld"

echo "Đang tạo AppIcon.icns 3 Thế Giới (Đại Dương - Rừng Đêm - Vũ Trụ)..."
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

let insetRect = CGRect(x: 52, y: 52, width: 920, height: 920)
let bgPath = CGPath(roundedRect: insetRect, cornerWidth: 210, cornerHeight: 210, transform: nil)
ctx.saveGState()
ctx.addPath(bgPath)
ctx.clip()

let cs = CGColorSpaceCreateDeviceRGB()
// Deep night sky -> forest emerald -> nebula violet gradient
let bgColors = [
    NSColor(srgbRed: 0.04, green: 0.14, blue: 0.28, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.06, green: 0.24, blue: 0.26, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.18, green: 0.11, blue: 0.34, alpha: 1.0).cgColor
] as CFArray
if let grad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.5, 1.0]) {
    ctx.drawLinearGradient(grad, start: CGPoint(x: 100, y: 950), end: CGPoint(x: 920, y: 70), options: [])
}

// Soft glowing radial aura at center
let glowColors = [
    NSColor(srgbRed: 0.22, green: 0.85, blue: 0.92, alpha: 0.24).cgColor,
    NSColor(srgbRed: 0.55, green: 0.45, blue: 0.95, alpha: 0.12).cgColor,
    NSColor.clear.cgColor
] as CFArray
if let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0.0, 0.5, 1.0]) {
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 512), startRadius: 0, endCenter: CGPoint(x: 512, y: 512), endRadius: 430, options: [])
}
ctx.restoreGState()

// Crisp outer border highlight
ctx.addPath(bgPath)
ctx.setStrokeColor(NSColor(srgbRed: 0.65, green: 0.92, blue: 0.98, alpha: 0.32).cgColor)
ctx.setLineWidth(6)
ctx.strokePath()

// Minimalist glowing 3-layer cascading desktop windows / worlds icon
func drawWorldCard(rect: CGRect, fillTop: NSColor, fillBot: NSColor, border: NSColor, accentDot: NSColor) {
    let p = CGPath(roundedRect: rect, cornerWidth: 44, cornerHeight: 44, transform: nil)
    ctx.saveGState()
    ctx.addPath(p)
    ctx.clip()
    if let cg = CGGradient(colorsSpace: cs, colors: [fillTop.cgColor, fillBot.cgColor] as CFArray, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(cg, start: CGPoint(x: rect.minX, y: rect.maxY), end: CGPoint(x: rect.maxX, y: rect.minY), options: [])
    }
    ctx.restoreGState()

    ctx.addPath(p)
    ctx.setStrokeColor(border.cgColor)
    ctx.setLineWidth(14)
    ctx.strokePath()

    // Tiny luminous world emblem inside upper-left corner of card
    let dotRect = CGRect(x: rect.minX + 42, y: rect.maxY - 68, width: 26, height: 26)
    ctx.setFillColor(accentDot.cgColor)
    ctx.fillEllipse(in: dotRect)
}

// Back card (Cosmic Violet - MacSpace)
drawWorldCard(
    rect: CGRect(x: 332, y: 392, width: 420, height: 310),
    fillTop: NSColor(srgbRed: 0.24, green: 0.14, blue: 0.48, alpha: 0.92),
    fillBot: NSColor(srgbRed: 0.10, green: 0.08, blue: 0.28, alpha: 0.96),
    border: NSColor(srgbRed: 0.68, green: 0.56, blue: 0.99, alpha: 0.95),
    accentDot: NSColor(srgbRed: 0.99, green: 0.85, blue: 0.35, alpha: 0.95)
)

// Middle card (Night Forest Emerald - MacForest)
drawWorldCard(
    rect: CGRect(x: 272, y: 322, width: 420, height: 310),
    fillTop: NSColor(srgbRed: 0.08, green: 0.36, blue: 0.32, alpha: 0.95),
    fillBot: NSColor(srgbRed: 0.04, green: 0.18, blue: 0.20, alpha: 0.98),
    border: NSColor(srgbRed: 0.36, green: 0.92, blue: 0.78, alpha: 0.95),
    accentDot: NSColor(srgbRed: 0.98, green: 0.88, blue: 0.30, alpha: 0.95)
)

// Front card (Ocean Cyan - MacFish)
drawWorldCard(
    rect: CGRect(x: 212, y: 252, width: 420, height: 310),
    fillTop: NSColor(srgbRed: 0.06, green: 0.36, blue: 0.58, alpha: 0.96),
    fillBot: NSColor(srgbRed: 0.03, green: 0.16, blue: 0.34, alpha: 0.98),
    border: NSColor(srgbRed: 0.45, green: 0.92, blue: 1.00, alpha: 1.0),
    accentDot: NSColor.white.withAlphaComponent(0.95)
)

// Stylized luminous wave/horizon curve inside the front card
ctx.saveGState()
let frontClip = CGPath(roundedRect: CGRect(x: 212, y: 252, width: 420, height: 310), cornerWidth: 44, cornerHeight: 44, transform: nil)
ctx.addPath(frontClip)
ctx.clip()

ctx.beginPath()
ctx.move(to: CGPoint(x: 212, y: 345))
ctx.addCurve(to: CGPoint(x: 632, y: 365), control1: CGPoint(x: 340, y: 420), control2: CGPoint(x: 495, y: 290))
ctx.setStrokeColor(NSColor(srgbRed: 0.65, green: 0.95, blue: 1.0, alpha: 0.85).cgColor)
ctx.setLineWidth(12)
ctx.setLineCap(.round)
ctx.strokePath()
ctx.restoreGState()

// Crisp 4-point portal star top-left
func drawStar(center: CGPoint, r: CGFloat) {
    ctx.beginPath()
    ctx.move(to: CGPoint(x: center.x, y: center.y + r))
    ctx.addQuadCurve(to: CGPoint(x: center.x + r, y: center.y), control: CGPoint(x: center.x + r * 0.2, y: center.y + r * 0.2))
    ctx.addQuadCurve(to: CGPoint(x: center.x, y: center.y - r), control: CGPoint(x: center.x + r * 0.2, y: center.y - r * 0.2))
    ctx.addQuadCurve(to: CGPoint(x: center.x - r, y: center.y), control: CGPoint(x: center.x - r * 0.2, y: center.y - r * 0.2))
    ctx.addQuadCurve(to: CGPoint(x: center.x, y: center.y + r), control: CGPoint(x: center.x - r * 0.2, y: center.y + r * 0.2))
    ctx.closePath()
    ctx.setFillColor(NSColor.white.withAlphaComponent(0.95).cgColor)
    ctx.fillPath()
}
drawStar(center: CGPoint(x: 245, y: 745), r: 34)
drawStar(center: CGPoint(x: 785, y: 255), r: 26)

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
    <string>MacWorld</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.macworld</string>
    <key>CFBundleName</key>
    <string>MacWorld</string>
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
