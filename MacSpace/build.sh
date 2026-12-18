#!/bin/bash
set -e

APP_NAME="MacSpace.app"
pkill -x MacSpace || true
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

echo "Đang biên dịch MacSpace (Swift native tối ưu)..."
compile_swift "MacSpace.swift" "$APP_NAME/Contents/MacOS/MacSpace"

echo "Đang tạo AppIcon.icns Vũ Trụ & Phi Thuyền..."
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

// Deep Space cosmic night blue -> nebula violet squircle background
let insetRect = CGRect(x: 52, y: 52, width: 920, height: 920)
let bgPath = CGPath(roundedRect: insetRect, cornerWidth: 210, cornerHeight: 210, transform: nil)
ctx.saveGState()
ctx.addPath(bgPath)
ctx.clip()

let cs = CGColorSpaceCreateDeviceRGB()
let bgColors = [
    NSColor(srgbRed: 0.03, green: 0.05, blue: 0.16, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.10, green: 0.09, blue: 0.30, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.22, green: 0.11, blue: 0.38, alpha: 1.0).cgColor
] as CFArray
if let grad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.55, 1.0]) {
    ctx.drawLinearGradient(grad, start: CGPoint(x: 200, y: 972), end: CGPoint(x: 824, y: 52), options: [])
}

// Cosmic nebula cyan/violet glow in center
let glowColors = [
    NSColor(srgbRed: 0.22, green: 0.74, blue: 0.97, alpha: 0.24).cgColor,
    NSColor(srgbRed: 0.65, green: 0.54, blue: 0.98, alpha: 0.14).cgColor,
    NSColor.clear.cgColor
] as CFArray
if let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0.0, 0.48, 1.0]) {
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 512), startRadius: 0, endCenter: CGPoint(x: 512, y: 512), endRadius: 420, options: [])
}
ctx.restoreGState()

// Subtle outer rim stroke
ctx.addPath(bgPath)
ctx.setStrokeColor(NSColor(srgbRed: 0.49, green: 0.83, blue: 0.99, alpha: 0.28).cgColor)
ctx.setLineWidth(6)
ctx.strokePath()

// Minimalist line-art ringed planet + sleek starship silhouette
let cx: CGFloat = 500, cy: CGFloat = 500
let planetRect = CGRect(x: cx - 175, y: cy - 175, width: 350, height: 350)

// Back arc of tilted ring
ctx.saveGState()
ctx.translateBy(x: cx, y: cy)
ctx.rotate(by: -0.44)
let ringPath = CGMutablePath()
ringPath.addEllipse(in: CGRect(x: -310, y: -74, width: 620, height: 148))
let strokedRing = ringPath.copy(strokingWithWidth: 32, lineCap: .round, lineJoin: .round, miterLimit: 4)
ctx.addPath(strokedRing)
ctx.clip()
let ringGradColors = [
    NSColor(srgbRed: 0.22, green: 0.74, blue: 0.97, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.99, green: 0.88, blue: 0.28, alpha: 1.0).cgColor
] as CFArray
if let rg = CGGradient(colorsSpace: cs, colors: ringGradColors, locations: [0.0, 1.0]) {
    ctx.drawLinearGradient(rg, start: CGPoint(x: -310, y: 0), end: CGPoint(x: 310, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}
ctx.restoreGState()

// Planet sphere circle line-art with dark space mask fill so front ring stays readable
ctx.setFillColor(NSColor(srgbRed: 0.06, green: 0.07, blue: 0.22, alpha: 0.86).cgColor)
ctx.fillEllipse(in: planetRect)

let planetStroke = CGPath(ellipseIn: planetRect, transform: nil).copy(strokingWithWidth: 30, lineCap: .round, lineJoin: .round, miterLimit: 4)
ctx.saveGState()
ctx.addPath(planetStroke)
ctx.clip()
let pColors = [
    NSColor(srgbRed: 0.38, green: 0.90, blue: 0.99, alpha: 1.0).cgColor,
    NSColor(srgbRed: 0.65, green: 0.55, blue: 0.98, alpha: 1.0).cgColor
] as CFArray
if let pg = CGGradient(colorsSpace: cs, colors: pColors, locations: [0.0, 1.0]) {
    ctx.drawLinearGradient(pg, start: CGPoint(x: cx - 180, y: cy + 180), end: CGPoint(x: cx + 180, y: cy - 180), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}
ctx.restoreGState()

// Front lower-half of tilted ring overlapping planet
ctx.saveGState()
ctx.translateBy(x: cx, y: cy)
ctx.rotate(by: -0.44)
let frontArc = CGMutablePath()
frontArc.addArc(center: .zero, radius: 1.0, startAngle: .pi, endAngle: .pi * 2.0, clockwise: false, transform: CGAffineTransform(scaleX: 310, y: 74))
ctx.addPath(frontArc)
ctx.setStrokeColor(NSColor(srgbRed: 0.99, green: 0.88, blue: 0.30, alpha: 0.96).cgColor)
ctx.setLineWidth(30)
ctx.setLineCap(.round)
ctx.strokePath()
ctx.restoreGState()

// Sleek minimalist starship darting top-right
ctx.saveGState()
ctx.translateBy(x: 695, y: 695)
ctx.rotate(by: 0.62)
let ship = CGMutablePath()
ship.move(to: CGPoint(x: 82, y: 0))
ship.addLine(to: CGPoint(x: -54, y: 48))
ship.addLine(to: CGPoint(x: -24, y: 0))
ship.addLine(to: CGPoint(x: -54, y: -48))
ship.closeSubpath()
ctx.addPath(ship)
ctx.setFillColor(NSColor(srgbRed: 0.99, green: 0.88, blue: 0.30, alpha: 1.0).cgColor)
ctx.setStrokeColor(NSColor.white.cgColor)
ctx.setLineWidth(10)
ctx.setLineJoin(.round)
ctx.drawPath(using: .fillStroke)
ctx.restoreGState()

// Crisp 4-point cyan & gold stars
func drawStar(center: CGPoint, r: CGFloat, color: NSColor) {
    if let sg = CGGradient(colorsSpace: cs, colors: [color.withAlphaComponent(0.7).cgColor, NSColor.clear.cgColor] as CFArray, locations: [0.0, 1.0]) {
        ctx.drawRadialGradient(sg, startCenter: center, startRadius: 0, endCenter: center, endRadius: r * 1.9, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
    ctx.beginPath()
    ctx.move(to: CGPoint(x: center.x, y: center.y + r))
    ctx.addQuadCurve(to: CGPoint(x: center.x + r, y: center.y), control: CGPoint(x: center.x + r * 0.18, y: center.y + r * 0.18))
    ctx.addQuadCurve(to: CGPoint(x: center.x, y: center.y - r), control: CGPoint(x: center.x + r * 0.18, y: center.y - r * 0.18))
    ctx.addQuadCurve(to: CGPoint(x: center.x - r, y: center.y), control: CGPoint(x: center.x - r * 0.18, y: center.y - r * 0.18))
    ctx.addQuadCurve(to: CGPoint(x: center.x, y: center.y + r), control: CGPoint(x: center.x - r * 0.18, y: center.y + r * 0.18))
    ctx.closePath()
    ctx.setFillColor(NSColor.white.cgColor)
    ctx.fillPath()
}

drawStar(center: CGPoint(x: 270, y: 745), r: 38, color: NSColor(srgbRed: 0.22, green: 0.88, blue: 0.99, alpha: 1.0))
drawStar(center: CGPoint(x: 785, y: 310), r: 28, color: NSColor(srgbRed: 0.99, green: 0.88, blue: 0.30, alpha: 1.0))
drawStar(center: CGPoint(x: 255, y: 295), r: 20, color: NSColor(srgbRed: 0.65, green: 0.55, blue: 0.98, alpha: 1.0))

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
    <string>MacSpace</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.macspace</string>
    <key>CFBundleName</key>
    <string>MacSpace</string>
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
