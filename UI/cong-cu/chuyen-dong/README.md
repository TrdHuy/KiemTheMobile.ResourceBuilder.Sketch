# Chuyển động và âm thanh giao diện (KiemTheMobile#416)

Hiệu ứng khi bấm nút, ra chiêu, mất máu, hiện thông báo, xong nhiệm vụ. Hình, bố cục và vùng chạm của nút giữ nguyên.

Trạng thái: đang chờ Owner chốt trên trang thử. Chưa đưa vào game.

## Tệp chép sang ktmcli

| Script trong thư mục này | Dùng để | Shader đi kèm trong `<Style>/asset/chuyen-dong/` |
|---|---|---|
| `nut_phan_hoi.gd` | Lún, mực loang, ánh kim chạy viền cho mọi `BaseButton`; viền sáng khi đang bật; lắc khi nút mờ | `nut.gdshader` |
| `o_ky_nang.gd` | Lớp phủ một nút kỹ năng: giữ, ra chiêu, vệt kiếm, quét hồi chiêu, lóe khi hồi xong, từ chối, đang chọn | `ky-nang.gdshader` |
| `thanh_tre.gd` | Lớp phủ thanh máu: vệt trễ, ánh khi hồi, nhịp đỏ khi dưới 30% | `thanh.gdshader` |
| `hien_muc.gd` | Hiện, tan như mực cho thông báo, bảng, cửa sổ; đóng dấu | `muc-loang.gdshader` |
| `am_giao_dien.gd` | Phát 12 tiếng theo `am.json`: 8 kênh cố định, giới hạn số bản cùng lúc và khoảng cách | không |

Chép kèm `mon/vet_muc.png`, `mon/dau_an.png` và `chuyen-dong.json` (mọi thời gian, màu, tên tiếng). Script không tự đọc tệp: nơi gọi nạp rồi đưa vào qua `nap()`.

## Cách gắn

```gdscript
phan_hoi.nap(shader_nut,vet_muc,so)          # so: nội dung chuyen-dong.json
phan_hoi.phat = am.phat
phan_hoi.gan(nut,"ngoc")                     # khóa trong so.nut, thêm "tron" hoặc "thoi" nếu nút không phải chữ nhật
phan_hoi.bat(nut,true)                       # Auto đang chạy

lop.nap(shader_ky_nang,vet_muc,so,duong_kinh,than_nut)
lop.bam(dung_duoc); lop.nha()                # theo ngón tay
lop.ra_chieu()                               # khi server nhận chiêu
lop.hoi(con_lai,tong)                        # mỗi khung lúc đang hồi

thanh.nap(shader_thanh,vet_muc,so); thanh.dat(mau/mau_day)
hien.hien(bang,"thong_bao"); hien.tan(bang,"thong_bao"); hien.dong_dau(dau,bang_nhiem_vu)
```

- `nut_phan_hoi.gd` thay phần hình của `button_audio.gd`, `o_ky_nang.gd` thay lớp sáng `light` trong `skill_slot.gd`. Cần điều khiển giữ `stick.gd` đang có.
- Nút trong suốt đặt trên hình thì ghi hình vào meta `picture`, giống `button_audio.gd`.
- Nút có `material` riêng thì không gắn được hiệu ứng, script bỏ qua.
- Đổi chiêu trong ô thì gọi `lop.quen()` trước, để không báo hồi xong nhầm.

## Chi phí

- Nút đang bấm: không thêm node, không thêm lần vẽ của riêng hiệu ứng; vật liệu khác nên có thể tách mẻ vẽ. Tối đa 8 vật liệu dùng lại.
- Kỹ năng: một ô vuông rộng gấp đôi nút, chỉ hiện khi có việc. Thanh máu: một ô, chỉ hiện khi mất máu, vừa hồi hoặc máu thấp.
- Bảng hiện như mực: không thêm lần vẽ. Không shader nào đọc màn hình.

## Trang thử

Nguồn ở `<Style>/nguon/chuyen-dong/choi/`. Trang chạy nguyên các tệp trên và lấy `button_audio.gd`, `skill_slot.gd`, `stick.gd` từ ktmcli lúc dựng để so với bản đang có.

```bash
python cong-cu/chuyen-dong/dung_choi.py ThuyMac --client <ktmcli>/client --am <thư mục có am.json> \
  --mau <web_nothreads_release.zip> --godot <Godot 4.7.2> --tam <thư mục tạm> --ra <thư mục web> \
  [--nguoi <hình nhân vật, không để trong repo>]
```

Trang chạy qua http nên script vá ba chỗ trong `index.js` của Godot. Đổi phiên bản Godot mà chỗ vá không còn thì script dừng và báo.
