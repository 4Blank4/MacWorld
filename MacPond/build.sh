#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="$SCRIPT_DIR/MacPond.app"
SRC_FILE="$SCRIPT_DIR/MacPond.swift"

pkill -x MacPond || true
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
    if ! swiftc -O "$src" -o "$out" -framework Cocoa 2> "$BUILD_LOG"; then
        if grep -q "redefinition of module 'SwiftBridging'" "$BUILD_LOG"; then
            echo "Phát hiện xung đột SwiftBridging trong Command Line Tools, đang biên dịch bằng fallback -vfsoverlay..."
            prepare_vfs
            swiftc -O -vfsoverlay "$VFS_FILE" "$src" -o "$out" -framework Cocoa
        else
            cat "$BUILD_LOG"
            exit 1
        fi
    fi
}

echo "Đang biên dịch MacPond (Swift native siêu nhẹ)..."
compile_swift "$SRC_FILE" "$APP_NAME/Contents/MacOS/MacPond"

generate_app_icon() {
    echo "Đang tạo AppIcon.icns Hồ Cá Koi Top-Down..."
    local iconset="$ICON_TMP/AppIcon.iconset"
    local gen_src="$ICON_TMP/gen_icon.swift"
    local gen_bin="$ICON_TMP/gen_icon"
    mkdir -p "$iconset"

    cat > "$gen_src" << 'SWIFT_EOF'
import Cocoa

let args = CommandLine.arguments
let outPath = args[1]
let sizePx = Int(args[2]) ?? 1024
let sz = CGFloat(sizePx)

let cs = CGColorSpaceCreateDeviceRGB()
let bi = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
guard let ctx = CGContext(data: nil, width: sizePx, height: sizePx, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: bi) else {
    exit(1)
}
ctx.setAllowsAntialiasing(true)
ctx.setShouldAntialias(true)

let pad = sz * 0.08
let rect = CGRect(x: pad, y: pad, width: sz - pad * 2, height: sz - pad * 2)
let radius = rect.width * 0.225
let bgPath = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)

// Deep jade-teal pond background gradient (#062830 -> #0D4A56)
ctx.saveGState()
ctx.addPath(bgPath)
ctx.clip()
let c1 = NSColor(srgbRed: 0.024, green: 0.157, blue: 0.188, alpha: 1.0).cgColor // #062830
let c2 = NSColor(srgbRed: 0.051, green: 0.290, blue: 0.337, alpha: 1.0).cgColor // #0D4A56
if let grad = CGGradient(colorsSpace: cs, colors: [c1, c2] as CFArray, locations: [0.0, 1.0]) {
    ctx.drawLinearGradient(grad, start: CGPoint(x: rect.minX, y: rect.minY), end: CGPoint(x: rect.maxX, y: rect.maxY), options: [])
}
// Soft sunlit water caustic glow in top-left corner
if let glow = CGGradient(colorsSpace: cs, colors: [
    NSColor(srgbRed: 0.20, green: 0.72, blue: 0.68, alpha: 0.26).cgColor,
    NSColor.clear.cgColor
] as CFArray, locations: [0, 1]) {
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: sz * 0.32, y: sz * 0.68), startRadius: 0, endCenter: CGPoint(x: sz * 0.32, y: sz * 0.68), endRadius: sz * 0.55, options: [])
}
ctx.restoreGState()

// Subtle inner border highlight
ctx.addPath(bgPath)
ctx.setStrokeColor(NSColor(srgbRed: 0.45, green: 0.90, blue: 0.85, alpha: 0.18).cgColor)
ctx.setLineWidth(max(1.5, sz * 0.01))
ctx.strokePath()

// Delicate white concentric water ripple rings
ctx.setStrokeColor(NSColor(srgbRed: 0.88, green: 0.98, blue: 1.0, alpha: 0.35).cgColor)
ctx.setLineWidth(max(1.2, sz * 0.012))
ctx.strokeEllipse(in: CGRect(x: sz * 0.24, y: sz * 0.22, width: sz * 0.52, height: sz * 0.52))
ctx.setStrokeColor(NSColor(srgbRed: 0.88, green: 0.98, blue: 1.0, alpha: 0.18).cgColor)
ctx.setLineWidth(max(1.0, sz * 0.009))
ctx.strokeEllipse(in: CGRect(x: sz * 0.16, y: sz * 0.14, width: sz * 0.68, height: sz * 0.68))

// Minimalist notched emerald lotus leaf at bottom-left
let leafCenter = CGPoint(x: sz * 0.34, y: sz * 0.34)
let leafR = sz * 0.165
let leafPath = CGMutablePath()
leafPath.move(to: leafCenter)
leafPath.addArc(center: leafCenter, radius: leafR, startAngle: 0.38, endAngle: .pi * 2 - 0.12, clockwise: false)
leafPath.closeSubpath()
ctx.saveGState()
ctx.addPath(leafPath)
ctx.clip()
if let lg = CGGradient(colorsSpace: cs, colors: [
    NSColor(srgbRed: 0.24, green: 0.72, blue: 0.50, alpha: 0.95).cgColor,
    NSColor(srgbRed: 0.10, green: 0.42, blue: 0.30, alpha: 0.95).cgColor
] as CFArray, locations: [0, 1]) {
    ctx.drawRadialGradient(lg, startCenter: leafCenter, startRadius: 0, endCenter: leafCenter, endRadius: leafR, options: [])
}
ctx.restoreGState()

// Top-down curved Kohaku Koi (white porcelain body + crimson spots) arching gracefully around lotus leaf
func koiSpine(_ s: CGFloat) -> CGPoint {
    // Graceful S/C curve from upper-left toward upper-right & curving down-right
    let ang = -0.35 + s * 1.45
    let r = sz * 0.23
    let cx = sz * 0.52
    let cy = sz * 0.46
    return CGPoint(x: cx + cos(ang + 1.8) * r, y: cy + sin(ang + 1.8) * r)
}
func koiHalfWidth(_ s: CGFloat) -> CGFloat {
    if s < 0.18 { return sz * (0.025 + 0.055 * sin((s / 0.18) * .pi * 0.5)) }
    if s < 0.72 { return sz * 0.080 * pow(1.0 - (s - 0.18) / 0.62, 0.78) }
    return sz * 0.022 * (1.0 - (s - 0.72) / 0.28)
}

let steps = 28
var leftPts: [CGPoint] = []
var rightPts: [CGPoint] = []
for i in 0...steps {
    let s = CGFloat(i) / CGFloat(steps)
    let p = koiSpine(s)
    let pNext = koiSpine(min(1.0, s + 0.02))
    let pPrev = koiSpine(max(0.0, s - 0.02))
    let dx = pNext.x - pPrev.x, dy = pNext.y - pPrev.y
    let len = max(0.001, hypot(dx, dy))
    let nx = -dy / len, ny = dx / len
    let hw = koiHalfWidth(s)
    leftPts.append(CGPoint(x: p.x + nx * hw, y: p.y + ny * hw))
    rightPts.append(CGPoint(x: p.x - nx * hw, y: p.y - ny * hw))
}

let koiPath = CGMutablePath()
koiPath.move(to: leftPts[0])
for pt in leftPts.dropFirst() { koiPath.addLine(to: pt) }
for pt in rightPts.reversed() { koiPath.addLine(to: pt) }
koiPath.closeSubpath()

// Tail fin at end of spine
let tailBase = koiSpine(0.88)
let tailTip = koiSpine(1.08)
let tdx = tailTip.x - tailBase.x, tdy = tailTip.y - tailBase.y
let tlen = max(0.001, hypot(tdx, tdy))
let tnx = -tdy / tlen, tny = tdx / tlen
let tailPath = CGMutablePath()
tailPath.move(to: tailBase)
tailPath.addQuadCurve(to: CGPoint(x: tailTip.x + tnx * sz * 0.085, y: tailTip.y + tny * sz * 0.085),
                      control: CGPoint(x: (tailBase.x + tailTip.x) * 0.5 + tnx * sz * 0.05, y: (tailBase.y + tailTip.y) * 0.5 + tny * sz * 0.05))
tailPath.addLine(to: CGPoint(x: tailBase.x + tdx * 0.62, y: tailBase.y + tdy * 0.62))
tailPath.addLine(to: CGPoint(x: tailTip.x - tnx * sz * 0.085, y: tailTip.y - tny * sz * 0.085))
tailPath.closeSubpath()

ctx.setFillColor(NSColor.white.withAlphaComponent(0.76).cgColor)
ctx.addPath(tailPath)
ctx.fillPath()

// Koi white body + crimson Kohaku markings
ctx.saveGState()
ctx.addPath(koiPath)
ctx.clip()
ctx.setFillColor(NSColor(srgbRed: 0.97, green: 0.98, blue: 1.0, alpha: 1.0).cgColor)
ctx.fill(CGRect(x: 0, y: 0, width: sz, height: sz))

ctx.setFillColor(NSColor(srgbRed: 0.90, green: 0.20, blue: 0.22, alpha: 1.0).cgColor)
let pHead = koiSpine(0.16)
ctx.fillEllipse(in: CGRect(x: pHead.x - sz * 0.06, y: pHead.y - sz * 0.06, width: sz * 0.12, height: sz * 0.12))
let pMid = koiSpine(0.45)
ctx.fillEllipse(in: CGRect(x: pMid.x - sz * 0.075, y: pMid.y - sz * 0.07, width: sz * 0.15, height: sz * 0.14))
ctx.restoreGState()

if let cg = ctx.makeImage() {
    let rep = NSBitmapImageRep(cgImage: cg)
    if let png = rep.representation(using: .png, properties: [:]) {
        try? png.write(to: URL(fileURLWithPath: outPath))
    }
}
SWIFT_EOF

    compile_swift "$gen_src" "$gen_bin"
    "$gen_bin" "$ICON_TMP/icon_1024.png" 1024

    for px in 16 32 64 128 256 512; do
        sips -z "$px" "$px" "$ICON_TMP/icon_1024.png" --out "$iconset/icon_${px}x${px}.png" >/dev/null
    done
    cp "$iconset/icon_32x32.png" "$iconset/icon_16x16@2x.png"
    cp "$iconset/icon_64x64.png" "$iconset/icon_32x32@2x.png"
    cp "$iconset/icon_256x256.png" "$iconset/icon_128x128@2x.png"
    cp "$iconset/icon_512x512.png" "$iconset/icon_256x256@2x.png"
    cp "$ICON_TMP/icon_1024.png" "$iconset/icon_512x512@2x.png"
    rm -f "$iconset/icon_64x64.png"

    iconutil -c icns "$iconset" -o "$APP_NAME/Contents/Resources/AppIcon.icns"
}

generate_app_icon

cat > "$APP_NAME/Contents/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>MacPond</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.macpond</string>
    <key>CFBundleName</key>
    <string>MacPond</string>
    <key>CFBundleDisplayName</key>
    <string>MacPond</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>12.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
EOF

touch "$APP_NAME"
echo "Biên dịch xong! Đang mở $APP_NAME..."
open "$APP_NAME"
