# MacWorld — Living Desktop Worlds for macOS

> **Bộ ứng dụng thế giới sống siêu nhẹ treo màn hình Desktop cho macOS & trình chuyển cảnh đồng bộ ảnh nền đa Không gian.**  
> *An ultra-lightweight pure Swift & Cocoa suite of interactive living desktop worlds and multi-Space wallpaper manager for macOS.*

[![macOS](https://img.shields.io/badge/macOS-12%2B-0A84FF?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Pure%20Swift%20%26%20Cocoa-Zero%20Dependencies-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org/)
[![CPU](https://img.shields.io/badge/CPU-~1--3%25-10B981?style=flat-square)](#-kiến-trúc-hiệu-năng--performance-architecture)
[![Universal](https://img.shields.io/badge/Binary-Apple%20Silicon%20%26%20Intel-6366F1?style=flat-square)](https://github.com/4Blank4/MacWorld/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-F59E0B?style=flat-square)](./LICENSE)

---

## ✨ Giới thiệu / Overview

**MacWorld** là hệ sinh thái **8 thế giới sống tương tác trực tiếp trên màn hình Desktop** được viết 100% bằng **Swift thuần + AppKit / CoreGraphics / Core Animation** (không Electron, không WebView, không Metal/SpriteKit nặng máy, không thư viện ngoài).

Mỗi cảnh hoạt động như một cửa sổ trong suốt, xuyên chuột (`ignoresMouseEvents = true`) nằm sát lớp nền Desktop hoặc nổi tùy chọn, sử dụng **`CALayer` pooling + `CGImage` cache + Adaptive FPS** (chỉ tiêu tốn khoảng **~1–3% CPU** và **~20–26 MB RAM** trên màn hình Retina, tự động ngủ khi màn hình tắt).

- **Đồng bộ 6+ Không gian (Multi-Space Sync):** `MacWorld.app` tự động đổi hình nền hệ thống (`nen.png`) theo cảnh đang bật và đồng bộ tức thì trên tất cả Mission Control Spaces.
- **Tương tác thẳng trên Desktop:** Click chuột trái vào vùng trống Desktop (hoặc giữ `Option + Click`) để thả mồi, gọi sét, tạo gợn sóng, phóng sao băng, tách xung dữ liệu... mà không làm ảnh hưởng các ứng dụng đang làm việc.
- **Song ngữ Tiếng Việt & English:** Toàn bộ bảng điều khiển Menu Bar hỗ trợ chuyển ngôn ngữ trực tiếp.

---

## 🌍 Danh sách các cảnh có sẵn / Available Worlds (8 Scenes)

| Cảnh / Scene | Chủ đề / Theme | Hiệu ứng & Tương tác nổi bật / Highlights | Hình nền / Preview |
| :--- | :--- | :--- | :---: |
| **`MacFish`** | Đại Dương & Đàn Cá<br>*Deep Ocean Aquarium* | 10 sinh vật biển vector (Cá Vàng, Hề, Neon Boids, Đuối, Rồng, Nóc, Sứa, Cua, Sò ngọc trai, Cá mồi), rong biển phát sáng, trí nhớ Bayes 8 vùng, click thả cám. | <img width="240" src="./MacFish/nen.png" alt="MacFish"> |
| **`MacForest`** | Rừng Đêm & Đom Đóm<br>*Mystic Night Forest* | Đom đóm vàng, Bướm Mặt Trăng, Linh hồn rừng, Chuồn chuồn nước, Cú mèo, Nhím rừng bờ rêu, dương xỉ & nấm phát sáng, mưa sao băng, click thả đốm sáng ma thuật. | <img width="240" src="./MacForest/nen.png" alt="MacForest"> |
| **`MacSpace`** | Vũ Trụ & Hạm Đội Quỹ Đạo<br>*Deep Space & Starships* | Bay vector 360° không bật tường, đường quỹ đạo cong bám chân trời hành tinh, Parallax 2 tầng theo chuột, click phá thiên thạch hoặc mở cổng nhảy Warp. | <img width="240" src="./MacSpace/nen.png" alt="MacSpace"> |
| **`MacZen`** | Vườn Thiền Sakura & Thu<br>*Zen Garden: Sakura & Autumn* | Trường gió mùa động, cánh hoa anh đào & lá phong lật 3D (`CATransform3D`), mặt hồ gợn sóng đáy màn hình, đèn lồng trời/nước, hạc giấy & chuông gió. | <img width="240" src="./MacZen/nen.png" alt="MacZen"> |
| **`MacCircuit`** | Mạch Dữ Liệu Số<br>*Digital Circuit & Data Pulse* | Đồ thị mạch PCB chuẩn góc 0°/45°/90°, gói dữ liệu lóe sáng nút & tách nhánh, thanh quét đồng bộ, lưới ngắm theo chuột, click bắn 8 tia xung dữ liệu. | <img width="240" src="./MacCircuit/nen.png" alt="MacCircuit"> |
| **`MacRealm`** | Vương Quốc Pixel 16-bit<br>*Tiny Pixel Fantasy Realm* | Pixel Art sắc cạnh (`nearest-neighbor`, viền tối 1px): tổ đội Hiệp sĩ/Pháp sư/Cung thủ, Slime, Mèo phù thủy, Rồng & Tàu bay Giả kim, click Quản trò RPG. | <img width="240" src="./MacRealm/nen.png" alt="MacRealm"> |
| **`MacStorm`** | Đêm Bão Sét & Biển Mây<br>*Midnight Lightning Storm* | Tia sét phân nhánh Midpoint Displacement (`CAShapeLayer`) chớp 2 nhịp, sương bão mềm hòa nền, mưa xiên theo gió giật, cầu sét tia điện động & vùng rẽ mưa quanh chuột. | <img width="240" src="./MacStorm/nen.png" alt="MacStorm"> |
| **`MacPond`** | Hồ Cá Koi (Top-Down)<br>*Top-Down Zen Koi Pond* | Góc nhìn thẳng 90° từ trên xuống, uốn thân cá Koi 15 frame cong sống lưng (5 dòng cá Nhật), 5 tầng chiều sâu `zPosition` giúp cá bơi luồn dưới lá sen, chuồn chuồn & sóng lướt chuột. | <img width="240" src="./MacPond/nen.png" alt="MacPond"> |

---

## 🚀 Hướng dẫn cài đặt & sử dụng / Installation & Usage

### Cách 1 — Dành cho người dùng phổ thông (Tải về chạy ngay)
*Recommended for non-developers — Pre-built Universal Binary (`arm64` + `x86_64`).*

1. Tải gói **`MacWorld-v1.0.0-macOS-universal.zip`** tại trang **[GitHub Releases](https://github.com/4Blank4/MacWorld/releases)**.
2. Giải nén file `.zip` để nhận thư mục `MacWorld/` (chứa sẵn `MacWorld.app` và 8 thư mục cảnh).
3. Mở **`MacWorld.app`**.

> [!IMPORTANT]
> **Mở khóa bảo mật macOS Gatekeeper (lần đầu tiên):**  
> Do ứng dụng mã nguồn mở được biên dịch cục bộ chưa gắn chứng chỉ Apple Developer trả phí, lần đầu mở macOS có thể hỏi xác nhận bảo mật:
> - **Bằng chuột (2 bước):** Nhấp đúp `MacWorld.app` → bấm **Xong / Done** nếu bị chặn → vào **Cài đặt hệ thống (System Settings) → Quyền riêng tư & Bảo mật (Privacy & Security)** → kéo xuống bấm **Vẫn mở (Open Anyway)**.
> - **Hoặc 1 dòng lệnh Terminal** (mở khóa nhanh cho cả `MacWorld.app` và toàn bộ 8 cảnh cùng lúc):
>   ```bash
>   cd /đường/dẫn/tới/MacWorld
>   xattr -cr .
>   ```

---

### Cách 2 — Dành cho lập trình viên (Tự biên dịch từ mã nguồn)
*For developers — Requires macOS 12+ and Xcode Command Line Tools (`xcode-select --install`).*

```bash
git clone https://github.com/4Blank4/MacWorld.git
cd MacWorld

# Biên dịch toàn bộ MacWorld và 8 cảnh (hỗ trợ cả --universal và --no-launch)
chmod +x build_all.sh
./build_all.sh --universal --no-launch

# Khởi chạy trình quản lý MacWorld
open MacWorld.app
```

> [!TIP]
> Cả `./build_all.sh` lẫn từng script `./build.sh` riêng lẻ đều tích hợp sẵn cơ chế fallback `-vfsoverlay` tự động xử lý lỗi trùng module `SwiftBridging` trên Xcode Command Line Tools mà không chỉnh sửa file hệ thống.

---

## 🎛 Tính năng của `MacWorld.app` / Manager Features

- **Tự động nhận diện cảnh mới (Auto-Discovery):** Quét toàn bộ thư mục con cấp 1 cạnh `MacWorld.app`; bất kỳ thư mục nào có `*.app` (và tùy chọn `nen.png`/`nen.jpg`/`.heic`) sẽ tự động hiển thị thành thẻ cảnh mới.
- **Chuyển cảnh sạch sẽ 1-click:** Tự động tắt app cảnh cũ, đổi ảnh nền hệ thống (`nen.png`) sang thư mục đệm định danh duy nhất (tránh lỗi cache của `WallpaperAgent`) và khởi chạy ngầm cảnh mới không cướp focus.
- **Đồng bộ nền đa Không gian (6+ Spaces):** Kết hợp lắng nghe `activeSpaceDidChangeNotification` và lớp nền đồng bộ tức thì ở mức `kCGDesktopWindowLevel` (nằm dưới icon Desktop và dưới toàn bộ 8 app hiệu ứng).
- **3 chế độ chuyển đổi tự động:**
  1. **Cố định (*Fixed*):** Giữ nguyên cảnh bạn chọn.
  2. **Theo khung giờ (*Time of Day*):** Tự chuyển cảnh theo giờ trong ngày (ví dụ: Sáng *Đại Dương*, Tối *Rừng Đêm*, Khuya *Vũ Trụ*).
  3. **Định kỳ (*Interval*):** Tự đổi cảnh tuần tự hoặc ngẫu nhiên sau mỗi 15 phút – 4 giờ.
- **Khôi phục nền gốc:** Nút **Tắt cảnh (Về nền gốc)** tắt toàn bộ app hiệu ứng, ẩn lớp nền đồng bộ và trả lại đúng hình nền macOS ban đầu của bạn.

---

## 📁 Cấu trúc dự án & Thêm cảnh mới / Project Structure

```text
MacWorld/
├── MacWorldSource/         # Mã nguồn & script build trình quản lý MacWorld.app
│   ├── MacWorld.swift
│   └── build.sh
├── MacFish/                # Mỗi thư mục cảnh gồm mã nguồn, build.sh và ảnh nền
│   ├── MacFish.swift
│   ├── build.sh
│   └── nen.png
├── MacForest/ ... MacPond/ # 7 cảnh độc lập còn lại
├── build_all.sh            # Script biên dịch toàn bộ (--universal, --no-launch)
├── package_release.sh      # Script đóng gói zip sạch cho người dùng cuối
├── README.md
├── CONTRIBUTING.md
└── LICENSE
```

**Muốn tự thêm một cảnh mới?**  
Chỉ cần tạo một thư mục con cạnh `MacWorld.app` (ví dụ `MyCustomScene/`) chứa file ứng dụng `*.app` và ảnh nền `nen.png`, sau đó bấm nút **Quét lại / Rescan** trong `MacWorld.app` — cảnh mới sẽ xuất hiện ngay! Xem chi tiết tại [CONTRIBUTING.md](./CONTRIBUTING.md).

---

## 🔒 Quyền riêng tư / Privacy

- **100% cục bộ (Offline-only):** Không gửi bất kỳ dữ liệu đo lường, phân tích hay kết nối Internet nào.
- **Không cần quyền Accessibility cho hiệu ứng click:** Nhận diện click Desktop dùng `NSEvent.addGlobalMonitorForEvents` kết hợp lọc cửa sổ qua `CGWindowListCopyWindowInfo`.
- **Cấu hình riêng biệt:** Mỗi ứng dụng lưu cài đặt dưới dạng JSON cục bộ tại `~/Library/Application Support/<AppName>/config.json`.

---

## 📄 Giấy phép / License

Phát hành theo giấy phép [MIT License](./LICENSE) © 2026 [4Blank4](https://github.com/4Blank4).
