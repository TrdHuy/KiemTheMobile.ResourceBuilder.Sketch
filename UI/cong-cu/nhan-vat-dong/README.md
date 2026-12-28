# Nhân vật chuyển động

Nam và nữ cho màn chọn và tạo nhân vật, thay hoạt ảnh nhiều khung của `role_intro.gd`. Shader uốn một tấm tranh theo đồng hồ, nên hình mới ở mỗi nhịp màn hình và một vòng luôn dài 3 giây dù máy chạy bao nhiêu Hz.

- **Đoạn 1:** hiện ra từ mực loang trong 1,4 giây, phát một lần.
- **Đoạn 2:** đứng thở, tóc và áo bay, lặp mãi.

## File

| File | Nội dung |
|---|---|
| `asset/nhan-vat-dong/nhan_vat_dong.gdshader` | Uốn tranh, mực loang, bóng dưới chân |
| `nhan_vat_dong.gd` | `Node2D` nạp dữ liệu, giữ đồng hồ, vẽ cánh hoa |
| `asset/nhan-vat-dong/<tên>/than.png`, `ngoc.png` | Tranh đã tách ngọc bội và vá áo phía sau |
| `asset/nhan-vat-dong/<tên>/truong.bin` | Bản đồ chuyển động, bốn lưới RGBA nửa chính xác (`FORMAT_RGBAH`) |
| `asset/nhan-vat-dong/<tên>/nhieu.png`, `thong_so.json` | Vân mực; vị trí, kích thước, thời gian |

Mỗi nhân vật khoảng 2,6 MB trên đĩa và 5 MB bộ nhớ hình.

## Tích hợp vào client

```gdscript
var m = preload("nhan_vat_dong.gd").new()
add_child(m)
m.nap(thu_muc, shader)                              # thư mục nam hoặc nu
m.position = Vector2(rong / 2, cao * 0.783)         # gốc của node là gót chân
m.scale = Vector2.ONE * cao * 0.657 / m.cfg.cao
```

- **Vào bản cài client:** `nhan_vat_dong.gd` và bản chép của `nhan_vat_dong.gdshader`. Thêm lần đầu phải ra bản client mới. Shader sửa ở folder style, xem [Đặt file ở đâu](../../README.md#đặt-file-ở-đâu).
- **Vào gói nội dung trên CDN:** thư mục `UI/<Style>/asset/nhan-vat-dong/`. Sau này đổi tranh hoặc độ bay chỉ cần đăng gói mới, miễn định dạng dữ liệu không đổi.
- Client cũ chưa có code này, nên giữ hoạt ảnh cũ trong gói cho tới khi hết hỗ trợ các bản đó.
- Node tự phát từ đầu khi hiện ra và dừng khi bị ẩn. Gọi `phat()` để phát lại.
- `nap()` đọc file từ thư mục. Client đọc nội dung từ gói zip thì thay các dòng đọc file trong `nap()`.
- Nạp `than.png`, `ngoc.png`, `nhieu.png` nguyên dạng, không nén mất dữ liệu. `truong.bin` phải giữ đúng từng byte.
- Mới chạy bằng `gl_compatibility` trên Linux. Cần đo tốc độ khung hình trên điện thoại.

## Làm hoặc sửa nhân vật

Cần Python có `numpy`, `scipy`, `Pillow`. Tranh lấy từ `asset/vao-game/mon/nhan_vat_<tên>.png`. Chuyển động viết theo từng tranh trong `nguon/nhan-vat-dong/<tên>.py` của style, dùng các hàm có sẵn ở `chung.py`.

1. `chuan_bi.py <Style> <tên>`: dựng dữ liệu, đo độ kéo giãn vải. Từ 0,5 trở lên là không đạt.
2. `quay.gd`: quay bằng Godot của ktmcli ở 60 hình/giây, khung 2230×1080 (đặt cỡ này trong `override.cfg`).
3. `do_giat.py <thư mục png> <Style>/cau-hinh/nhan-vat-dong/vung_<tên>.json 1.4 3 60 <Style>/asset/nhan-vat-dong/<tên>/thong_so.json`: đo trên hình đã quay. Giày phải đứng yên, từng vùng đổi tốc độ đều, vòng lặp khép kín, không có hình chớp.
4. `tam_soi.py`: ghép tấm phóng to cho người hoặc agent không tham gia làm soi lại.
