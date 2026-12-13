# GIF Legacy cho ticket và CI

Dùng Python 3.11+, Pillow 12.2.0 và UnityPy 1.25.4. `DESIGNER` trỏ tới checkout KiemTheMobile có `layers/client_sort.py` ở revision `pinned-designer` của workflow. `RES` trỏ tới checkout Client.Resources_001 có các bundle và Git object ở `resource_commit` của legacy.json. Khi bỏ `--resources`, công cụ đọc qua gh với quyền đọc kho nguồn.

Từ root Sketch, tạo GIF hoặc kiểm tra một ZIP A3 đã có.

```bash
P=.github/scripts/character_sprites
python3 "$P/legacy_gif.py" "$DESIGNER" /tmp/ticket MeleeWFightStand --resources "$RES"
python3 "$P/legacy_gif.py" "$DESIGNER" /tmp/ride RideRun --mantle mantle01 --horse horse01 --resources "$RES"
python3 "$P/legacy_gif.py" "$DESIGNER" /tmp/all --resources "$RES"
# Cấu trúc đầu vào của CI là /tmp/replay/<action>/*-8dir.zip
python3 "$P/legacy.py" /tmp/replay "$DESIGNER" --resources "$RES"
python3 -m unittest discover -s "$P"
```

- Mỗi GIF local đi kèm JSON chứa commit, đường dẫn, SHA Git của bundle, padding mỗi cạnh, thời gian từng pose, loop và SHA-256 GIF. Chỉ đính ảnh cần review. Giữ bundle gốc trong kho riêng.
- Chọn `--sex Male|Female`, `--armor`, `--helm`, `--weapon`, `--mantle`, `--horse`. Dùng `--horse none` để xem riêng người cưỡi. Giữ nguyên thứ tự S, SW, W, NW, N, NE, E, SE. Canvas mặc định 320 × 240 mỗi ô được mở rộng đối xứng khi cần tránh cắt hình.
- Preview local dùng 500 ms cho Die, 520 ms cho Walk/Run, 1.000 ms cho các action khác. Dùng `--duration-ms` và `--loop` hoặc `--no-loop` theo thời lượng Client đã chốt. CI lấy timeline A3 trong ZIP.
- `legacy.json` liệt kê các action hợp lệ. Thứ tự ưu tiên từ cao xuống thấp là tham số local, `overrides` theo tên action, Armor/Helm từ manifest, nhóm action, mặc định. Ví dụ `"overrides": {"RideRun":{"horse":"horse02"}}`. Kiểm đủ tám hướng trước khi đổi trang bị mẫu. `layer_exceptions` khai báo layer tồn tại theo giới tính, bộ và action, với `*` cho cả bộ.
- Gốc tọa độ Client nằm ở góc dưới trái canvas cơ sở 320 × 240. Với canvas A3 mở rộng đối xứng, pivot Unity bù padding dưới và trái theo kích thước thực (320 × 288 → [0, 24/288]). Manifest giữ riêng pivot chiếu từ Blender và `client_anchor_px_top_left`; không dùng điểm chiếu Blender thay cho gốc Client. GIF so sánh dựng Legacy độc lập rồi căn hai ảnh theo pivot import, không căn theo silhouette. Canvas nhỏ hơn hoặc padding lẻ không được suy đoán.
- Mã ngựa lấy từ CharacterAnimation2D.cs. Dùng đúng tên sprite `HORSEFONT` (12), `HORSEMID` (13), `HORSEBACK` (14). Mantle có ID 16. Thứ tự vẽ theo XML của Client. Chỉ thay cách ghép Legacy, không ghi lại ZIP A3.
- Khi cập nhật tools, commit script trước rồi ghim SHA đầy đủ của commit đó ở `SKETCH_TOOLS_SHA` trong commit tiếp theo. Workflow tải script từ SHA đã ghim.
