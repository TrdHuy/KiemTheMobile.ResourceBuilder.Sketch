# UI Thủy Mặc

Hình và font cho toàn bộ UI trong game của KiemTheMobile#315 (màn 1 đến 141), dựng theo `concept/`.

| Thư mục | Nội dung |
|---|---|
| `font/` | `ChiTangBong-Title.ttf`, `ChiTangBong-Text.ttf` và script dựng |
| `icon/` | Icon ứng dụng. Owner chọn `hiep`: lắp các file trong `icon/xuat/hiep/`. `kiem` là phương án không dùng, giữ để tham khảo |
| `vao-game/` | Tranh nhân vật nam, nữ, logo, bốn nền toàn màn hình, thẻ chọn nhân vật, nút giới tính, ô tên |
| `nhan-vat-dong/` | Nhân vật nam, nữ chuyển động cho màn chọn và tạo nhân vật, xem [README](nhan-vat-dong/README.md) |
| `chan-dung/` | 11 chân dung người chơi, tên trùng `SpriteName` của client (`Male_1`, `Female_1`...) |
| `ky-nang/` | Icon kỹ năng, tên là mã icon của client (`708-1`...). Có Võ Đang, Thiếu Lâm, Thiên Vương, Đường Môn, Ngũ Độc, Nga My, Thúy Yên |
| `chung/` | Khung, nền, nút, ô vật phẩm, tab, ô nhập, thanh, biểu tượng dùng ở mọi màn |
| `hud/` | Màn chính: chân dung, thanh máu, bản đồ nhỏ, kỹ năng, menu, PK |
| `nhan-vat/` | Ô trang bị, sân khấu nhân vật, ngũ hành, luyện hóa |
| `xa-hoi/` | Kênh chat, thư, bạn bè, tổ đội, gia tộc, bang hội |
| `hoat-dong/` | Phúc lợi, chúc phúc, bản đồ, mua bán, hồi sinh, hệ thống |

Trong mỗi nhóm: `mon/` là hình để tích hợp, `ui.json` là thông số, `xem.png` là bảng xem có tên, `tam/` là tấm gốc để cắt lại. Client chỉ cần `mon/`, `ui.json` và hai file `.ttf`.

## Đọc `ui.json`

- `mon.<tên>`: `rong`, `cao` là cỡ ảnh. Phần lớn ảnh lớn gấp đôi cỡ hiện trên khung 2230×1080, nên bật mipmap khi nhập.
- `lat`: lề trái, trên, phải, dưới của 9-slice, tính theo px của ảnh. Món không có `lat` thì giữ nguyên tỉ lệ khi phóng.
- Khi lề trên cộng lề dưới bằng chiều cao ảnh, món chỉ co theo chiều ngang. Thu món theo tỉ lệ `chiều cao cần / cao`, rồi mới kéo rộng.
- `quang`: phần quầng sáng nằm ngoài thân món. Đặt món rộng ra ngoài ô đúng chừng này để dòng đang chọn cao bằng dòng thường.
- `tb_*` là hình gợi ý cho ô trang bị trống. Đặt độ mờ khoảng 50% để người chơi không nhầm với món đang mặc.
- Bốn nền trong `vao-game/` phóng kín màn hình và cắt phần thừa. Vùng giữa để trống cho logo, biểu mẫu và nhân vật.
- `the_nv*` có ô tròn bên trái để đặt ảnh chân dung cắt tròn.
- `nhan_vat_*` là tranh gốc đứng yên, dùng để dựng `nhan-vat-dong/`. Trong game dùng bản chuyển động; tranh tĩnh chỉ để dự phòng, mép dưới ảnh là gót chân. Đặt chân ở khoảng 78% chiều cao màn hình, cao khoảng 710 px trên khung 1080, thêm bóng elip mờ dưới chân.
- `chan-dung/` và `ky-nang/` là đĩa tròn đặc, vẽ dưới khung. Đường kính và tâm tính theo khung: `khung_chan_dung` 0,70 chiều rộng, tâm (0,506; 0,492); `khung_muc_tieu` 0,69, tâm (0,498; 0,522); `vong_ky_nang` 0,84, tâm (0,497; 0,508); `vong_dang_chon` 0,71, tâm (0,503; 0,512).
- Màu nền icon kỹ năng cho biết loại chiêu: đỏ là đòn đánh, xanh mực là bị động, vàng là hỗ trợ và vòng sáng. Icon chưa có trong `ky-nang/` thì dùng hình cũ.
- `man.<số màn>`: món dùng cho màn đó, đánh số như trong #315. Bảng đọc nhanh ở [BANG-MAN.md](BANG-MAN.md). `chung/o_*` nghĩa là mọi món có tên bắt đầu bằng `o_`.

## Font

| Chỗ dùng | Font | Cỡ trên khung 1080 |
|---|---|---|
| Tiêu đề, nút, tab, nhãn chức năng | `ChiTangBong-Title` | từ 28 |
| Nội dung, số liệu | `ChiTangBong-Text` | từ 22 |
| Chat và tên trên đầu nhân vật | Font client đang dùng | giữ nguyên |

Chữ trên giấy sáng dùng `#23282d`, trên nền mực và nút màu dùng `#f6e7c1`. Chữ đặt thẳng lên cảnh game cần viền tối khoảng 6 px. Chiều cao dòng là 1,46 lần cỡ chữ.

## Icon ứng dụng

`icon/xuat/<phương án>/` có đủ file cho Android: `main_192.png`, ba lớp `adaptive_*_432.png` (hình, nền, đơn sắc) và `cua_hang_512.png` cho trang cửa hàng. Hình chính nằm trọn trong vùng tròn 66 dp nên không bị cắt ở mọi kiểu bo góc. Trong Godot, khai báo ở mục Launcher Icons của cấu hình xuất Android.

## Dựng lại

```bash
python cong-cu/gen.py nhan-vat/ngu_hanh --lai   # vẽ lại một tấm bằng Codex CLI, tốn quota
python cong-cu/cat.py nhan-vat                  # cắt tấm thành món và ghi ui.json
python cong-cu/xem.py nhan-vat                  # vẽ bảng xem
python cong-cu/icon.py                          # ghép icon ứng dụng đủ cỡ
python cong-cu/kiem.py                          # kiểm như CI
```

Mô tả từng món nằm ở `cong-cu/nguon.py`, cỡ xuất, lề và bảng màn ở `cong-cu/lap.py`. Cần Python có `pillow`, `numpy`, `scipy`, `fonttools`.

`cong-cu/smoke.gd` dựng chín màn mẫu trong project ktmcli bằng Godot 4.7.2. Lệnh chạy ghi ở đầu file, ảnh kết quả ở `thu/`.
