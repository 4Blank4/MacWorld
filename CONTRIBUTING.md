# Contributing to MacWorld

Cảm ơn bạn đã quan tâm đến việc đóng góp cho **MacWorld**!  
*Thank you for contributing to **MacWorld**!*

## Nguyên tắc kiến trúc / Architecture Guidelines

Để giữ toàn bộ hệ sinh thái **MacWorld** đạt mức **~1–3% CPU** và **~20–26 MB RAM** trên màn hình Retina:

1. **Pure Swift + Cocoa / CoreGraphics / Core Animation:** Không dùng thư viện ngoài (CocoaPods/SPM), không nhúng WebView/Electron.
2. **Zero Full-Screen Backing Store:** Các `NSView` hiệu ứng đặt `wantsLayer = true`, `wantsUpdateLayer = true`, `layerContentsRedrawPolicy = .never`, ưu tiên **`CALayer` pooling + `CGImage` cache** (hoặc `CAShapeLayer` pool cho vector nét mảnh).
3. **Adaptive FPS & Power Awareness:**
   - Hạ FPS khi nhàn rỗi (`12–22 FPS`), chỉ nâng lên `30 FPS` khi có tương tác người dùng hoặc hoạt cảnh cao.
   - Đặt `timer.tolerance` ~20% để hỗ trợ Timer Coalescing.
   - Tạm dừng timer hoàn toàn khi nhận `NSWorkspace.screensDidSleepNotification`.
4. **An toàn với lớp nền & Icon Desktop:**
   - Đặt `window.ignoresMouseEvents = true`.
   - Ở chế độ `Nằm sát nền Desktop`, đặt `window.level` cao hơn `CGWindowLevelForKey(.desktopWindow)` (khuyến nghị `CGWindowLevelForKey(.desktopIconWindow) - 1` hoặc `+ 1`) để không bị che bởi lớp nền đồng bộ của `MacWorld`.
5. **Tương thích cấu hình:**
   - Lưu cấu hình riêng tại `~/Library/Application Support/<AppName>/config.json`.
   - Triển khai `init(from decoder: Decoder)` với `decodeIfPresent` cho mọi trường mới.

## Cách thêm một cảnh `Mac*` mới / Adding a New Scene

1. Tạo thư mục con mới ở gốc dự án, ví dụ `MacAurora/`:
   - `MacAurora/MacAurora.swift`
   - `MacAurora/build.sh` (hỗ trợ tạo `.app`, `AppIcon.icns`, `Info.plist` với `LSUIElement = true`, và fallback `-vfsoverlay` cho `SwiftBridging`)
   - `MacAurora/nen.png` (ảnh nền đồng bộ đi kèm)
2. Kiểm tra biên dịch:
   ```bash
   ./build_all.sh --no-launch
   ```
3. Kiểm tra không có đường dẫn tuyệt đối cá nhân (`/Users/...`), ảnh chụp debug hoặc file `config.json` lọt vào `git status`.
4. Mở Pull Request mô tả rõ cơ chế render, mức CPU/RAM thực đo (`ps -o pcpu,rss`) và ảnh nền `nen.png`.
