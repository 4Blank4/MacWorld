#!/bin/bash
set -e

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
VERSION="${1:-v1.0.0}"
DIST_DIR="$ROOT_DIR/dist"
STAGE_DIR="$DIST_DIR/MacWorld"

echo "Cleaning previous dist directory..."
rm -rf "$DIST_DIR"
mkdir -p "$STAGE_DIR"

echo "Building all targets cleanly (--universal --no-launch)..."
"$ROOT_DIR/build_all.sh" --universal --no-launch

# Detect architecture of compiled MacWorld binary
MACWORLD_BIN="$ROOT_DIR/MacWorld.app/Contents/MacOS/MacWorld"
ARCH_TAG=$(uname -m)
if command -v lipo >/dev/null 2>&1 && lipo -info "$MACWORLD_BIN" 2>/dev/null | grep -q "x86_64" && lipo -info "$MACWORLD_BIN" 2>/dev/null | grep -q "arm64"; then
    ARCH_TAG="universal"
fi

ZIP_NAME="MacWorld-${VERSION}-macOS-${ARCH_TAG}.zip"
ZIP_PATH="$DIST_DIR/$ZIP_NAME"

# Copy MacWorld.app (clean copy without resource forks if possible)
cp -R "$ROOT_DIR/MacWorld.app" "$STAGE_DIR/MacWorld.app"

# Copy each scene folder with ONLY *.app and wallpaper (nen.*)
for d in "$ROOT_DIR"/Mac*; do
    [ -d "$d" ] || continue
    base=$(basename "$d")
    [ "$base" = "MacWorldSource" ] && continue
    [ "$base" = "MacWorld.app" ] && continue
    [ -d "$d/$base.app" ] || continue

    mkdir -p "$STAGE_DIR/$base"
    cp -R "$d/$base.app" "$STAGE_DIR/$base/$base.app"
    for ext in png jpg jpeg heic; do
        if [ -f "$d/nen.$ext" ]; then
            cp "$d/nen.$ext" "$STAGE_DIR/$base/nen.$ext"
            break
        fi
    done
done

# Create bilingual Gatekeeper instruction file for end users
cat > "$STAGE_DIR/HUONG-DAN-MO-APP.txt" << 'EOF'
================================================================================
MacWorld — Hướng Dẫn Mở Ứng Dụng (macOS Gatekeeper) / Quick Start Guide
================================================================================

[TIẾNG VIỆT]
Vì ứng dụng mã nguồn mở này được biên dịch thuần cục bộ (chưa ký Apple Developer ID
trả phí), lần đầu mở trên macOS có thể hiển thị cảnh báo bảo mật Gatekeeper.

Cách 1 (2 bước bằng chuột — Không cần Terminal):
  1. Nhấp đúp (hoặc Chuột phải -> Mở) vào MacWorld.app. Nếu bị chặn, bấm "Xong" (Done).
  2. Mở Cài đặt hệ thống (System Settings) -> Quyền riêng tư & Bảo mật
     (Privacy & Security) -> Kéo xuống phần Bảo mật -> Bấm "Vẫn mở" (Open Anyway).

Cách 2 (1 dòng lệnh Terminal — Mở khóa toàn bộ thư mục cảnh cùng lúc):
  Mở Terminal tại thư mục MacWorld và chạy:
    xattr -cr .

Sau khi mở MacWorld.app, biểu tượng 3 khung cửa sổ sẽ xuất hiện trên thanh Menu Bar.
Từ đó bạn có thể chuyển đổi qua lại toàn bộ các cảnh sống và ảnh nền chỉ với 1 click!

--------------------------------------------------------------------------------

[ENGLISH]
Because this open-source app suite is locally built without a paid Apple Developer
certificate, macOS Gatekeeper may ask for confirmation on first launch.

Option 1 (GUI — 2 steps):
  1. Double-click (or Right-click -> Open) MacWorld.app. Click "Done" if prompted.
  2. Open System Settings -> Privacy & Security -> scroll down -> click "Open Anyway".

Option 2 (One-line Terminal command — unlocks MacWorld and all scene apps at once):
  Run in Terminal inside the extracted MacWorld folder:
    xattr -cr .

Once opened, MacWorld appears in your Menu Bar so you can switch scenes and
sync wallpapers across all Desktop Spaces with one click!
================================================================================
EOF

echo "Packaging $ZIP_PATH ..."
(cd "$DIST_DIR" && ditto -c -k --sequesterRsrc --keepParent "MacWorld" "$ZIP_NAME")
rm -rf "$STAGE_DIR"

echo ""
echo "Release archive created successfully:"
echo "  $ZIP_PATH"
ls -lh "$ZIP_PATH"
