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
- Mã ngựa lấy từ CharacterAnimation2D.cs. Dùng đúng tên sprite `HORSEFONT` (12), `HORSEMID` (13), `HORSEBACK` (14). Mantle có ID 16. Thứ tự vẽ theo XML của Client. Chỉ thay cách ghép Legacy, không ghi lại ZIP A3.
- Khi cập nhật tools, commit script trước rồi ghim SHA đầy đủ của commit đó ở `SKETCH_TOOLS_SHA` trong commit tiếp theo. Workflow tải script từ SHA đã ghim.

## Hai loại ZIP và bản xuất sang Godot

Với model có `legacy-adapter.yml`, CI dựng A3 thuần và một bản tương thích
Legacy từ cùng cảnh gốc. Tool adapter có SHA riêng, không thay SHA Designer
trong model. Tệp `actions/<Tên>.legacy-adapter.yml` chỉ căn tư thế của action
đó. Model không kế thừa mà thiếu tệp này thì chỉ dùng hình thể chung. Model có
`base` phải có tệp cho mọi action: tệp ba dòng `version`, `action`, `source` trỏ
sang model gốc, hoặc tệp riêng có `fk`, `ik`. Thiếu tệp thì CI dừng và ghi tên bộ,
tên action. Nếu khai báo action mà thiếu adapter model, dừng để sửa cấu hình.

- Dùng `[sprite-build]` trong tiêu đề PR. Khi thay đổi hình thể chung, toàn bộ
  action của model nằm trong phạm vi. Khi chỉ thay tệp riêng, dựng action đó.
- Để nghiệm thu thử trên một action Armor00, thêm `[pilot:FreeNormalStand]`
  cùng tag build. Giới hạn này cũng áp dụng cho lần chuyển tự động khi merge.
  Có thể ghi nhiều action cách nhau bằng dấu phẩy, không có khoảng trắng. Bộ khác
  Armor00 ghi kèm tên bộ, ví dụ `[pilot:FreeRun,armor01.FreeRun]`.
  Bỏ tag pilot để dựng đầy đủ. Pilot không thay đổi cách kiểm tra cache.
- Hai artifact `armor00-sprites-yaml-FreeNormalStand` và
  `armor00-sprites-legacy-FreeNormalStand` dùng cùng định dạng ZIP bên trong.
  GIF gồm Legacy gốc, A3 thuần, A3 đã căn và áo đã căn ghép với phần còn lại
  của Legacy. Hai ZIP do hai job song song dựng từ cùng YAML và công cụ đã
  ghim. Khi tách ra vượt 256 job của GitHub, một job dựng cả hai như cũ.
  Từng lớp dùng pivot và thứ tự Client. Chỉ đăng ảnh đối chiếu,
  không đưa bundle nguồn vào ZIP. Khi số frame khác nhau, chọn tư thế áo
  theo tỷ lệ thời gian tại đầu frame Legacy.
- Workflow **Đưa sprite sang Godot** nhận `variant`. Chế độ `auto` chọn Legacy
  khi có cấu hình model, còn lại chọn A3. Dùng `a3` để lấy bản thuần hoặc
  `legacy` để yêu cầu bắt buộc có adapter. Nếu thiếu đúng loại ZIP thì dựng
  lại. Khi bật `rebuild`, chỉ nhận ZIP của chính lượt chạy đó.
- Khi thêm, sửa hoặc bỏ cấu hình riêng, cache Legacy của action mất hiệu lực.
  Thay đổi adapter model hoặc SHA công cụ adapter làm mất hiệu lực mọi ZIP
  Legacy của model. Cache A3 độc lập. SHA đầu vào, loại ZIP và SHA adapter
  nằm trong `manifest.json` ở mục `provenance`. ZIP A3 cũ chưa có trường
  `variant` vẫn dùng được cho chế độ A3 khi đầu vào khớp.
