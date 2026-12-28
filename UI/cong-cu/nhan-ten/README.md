# Nhãn trên đầu nhân vật (KiemTheMobile#335)

Bộ hình, shader và lớp vẽ mẫu cho tên, thanh máu, danh hiệu, tài phú, quan hàm, NPC, quái, đồ rơi, biển bày bán và
bong bóng chat. Kiểu dáng là đề xuất, chưa được duyệt.

## Tệp

| Tệp | Dùng để |
|---|---|
| `ThuyMac/asset/nhan-ten/nhan.png`, `nhan.json` | Atlas và thông số của khung, thanh, biểu tượng |
| `ThuyMac/asset/nhan-ten/quan-ham.png`, `quan-ham.json`, `nhieu.png` | Chữ, vật trang trí, nét khí và nhiễu của quan hàm |
| `nhan_khung.gdshader`, `nhan_chu.gdshader` | Hai shader dùng chung cho mọi khung và mọi chữ có hiệu ứng |
| `quan_ham.gdshader`, `quan_ham.gd` | Shader và phần dựng lưới của quan hàm |
| `nhan_lop.gd` | Lớp vẽ mẫu, chép vào client hoặc viết lại theo cùng cách |
| `ThuyMac/cau-hinh/nhan-ten.json` | Vùng cắt, màu và hiệu ứng từng bậc, bậc nào dùng khung nào |
| `ThuyMac/cau-hinh/quan-ham.json` | Chữ, màu, nét khí và mức hiệu ứng của 8 quan hàm |
| `ThuyMac/cau-hinh/hinh-ve.json` | Hình dáng 11 khung và ba vật trang trí quan hàm vẽ bằng lệnh |
| `hinh.py` | Bộ nét vẽ dùng chung: nét bút, mây cuộn, cánh, ngọc, vát cạnh, chất liệu |
| `dong_goi.py` | Ghép atlas: `python UI/cong-cu/nhan-ten/dong_goi.py UI/ThuyMac` |
| `quan_ham.py` | Dựng hình quan hàm: `python UI/cong-cu/nhan-ten/quan_ham.py UI/ThuyMac` |
| `thu.gd` | Cảnh thử bằng Godot |
| `ThuyMac/asset/font/ChiTangBong-NhanVat.ttf`, `ChiTangBong-BangHoi.ttf` | Font của nhãn, xem mục Font |

Sửa màu, quầng sáng hay kiểu danh hiệu thì sửa `cau-hinh/nhan-ten.json` rồi chạy lại `dong_goi.py`.
Sửa hình dáng khung, vương miện, sen, trúc thì sửa `cau-hinh/hinh-ve.json` rồi chạy lại cả hai lệnh.
Sửa quan hàm thì sửa `cau-hinh/quan-ham.json` rồi chạy lại `quan_ham.py`.

## Gắn vào client

```gdscript
lop.nap(anh, thong_so, shader_khung, shader_chu, font_nhan_vat, font_bang_hoi, font_title)   # thiếu gì thì đưa null hoặc {}
lop.nap_quan_ham(anh_quan_ham, nhieu, thong_so_quan_ham, shader_quan_ham)   # gọi sau nap
lop.dat(nguoi, vat, khac)                                             # gọi mỗi khung hình
```

`nhan.png` và `quan-ham.png` phải có mipmap, `nhieu.png` thì không cần. Nhập ảnh không nén, vì `quan-ham.png` chứa số liệu. Mỗi hàng cần `id` không đổi và `point` là điểm trên đầu, tính theo canvas của lớp.

| Hàng | Trường |
|---|---|
| `nguoi` | `hp`, `mp` (0 đến 100, -1 là ẩn), `hp_color`, `name`, `color`, `guild`, `title`, `personal`; tùy chọn: `danh_hieu`, `tai_phu`, `quan_ham` (lấy từ `bac_cua`), `pk` (1 đến 4), `doi` (`truong`, `vien`), `chat`, `chat_mo` (0 đến 1), `uu_tien` |
| `vat` | NPC: `bar` = false, `name`, `title`, `nhiem_vu` (`nv_nhan`, `nv_tra`). Quái: `bar` = true, `percent`, `name`, `title`, `cap`, `bac` (rỗng, `tinh_anh`, `boss`), `he` (1 kim, 2 mộc, 3 thủy, 4 hỏa, 5 thổ), `uu_tien` |
| `khac` | `kieu` = `roi`: `name`, `color`, `quy` (true thì có khung). `kieu` = `bien`: `name` |

- `bac_cua("tai_phu", tổng tài phú chia 10.000)`, `bac_cua("quan_ham", mã)`, `bac_cua("danh_hieu", mã)` trả về khung và màu. Tài phú và quan hàm có sẵn chữ; danh hiệu lấy chữ từ `personal`.
- Biển bày bán chỉ được vẽ. Client bắt bấm bằng `vung("k" + id)`.
- Bong bóng chat dùng `chat_mo` để mờ dần, client giữ đồng hồ như hiện nay.

## Font

| Font | Dùng cho | Cỡ |
|---|---|---|
| `ChiTangBong-NhanVat` | Tên người chơi, NPC, quái; danh hiệu | 31 |
| `ChiTangBong-BangHoi` | Bang hội, chức vụ, chức năng NPC, tài phú, cấp quái, số PK, đồ rơi, biển bày bán, bong bóng chat | 23 |
| `ChiTangBong-Title` | Chữ quan hàm trong `quan-ham.png`, và chữ quan hàm khi thiếu hình (cỡ 34) | |

Hai font đầu dựng theo bảng chữ CTB NhanVat và CTB BangHoi trong concept của #335, dùng chung bộ nét gốc `nguon/net-goc-nhan-ten/`.
BangHoi được gọt nét mảnh hơn. Chữ số trong hai font này không cùng bề rộng, nên không dùng cho cột số. Sửa cỡ thì sửa `KIEU` trong `nhan_lop.gd`.

## Vị trí và cỡ

Tính trên khung hình 2230x1080, lớp vẽ tự co theo cỡ màn hình. Người chơi xếp từ dưới lên, bắt đầu cách `point` 43 px:

| Phần | Cao | Rộng | Chữ |
|---|---|---|---|
| Thanh MP, thanh HP | 16, 20 | 170 | |
| Tài phú (bên trái thanh) | 32 đến 54 cả hoạ tiết | theo chữ | BangHoi 23 |
| Đội, PK (bên phải thanh) | 26 đến 36, 32 | theo hình | số PK BangHoi 23 |
| Tên | 34 | theo chữ | NhanVat 31 |
| Bang | 36, cờ 42 | theo chữ | BangHoi 23 |
| Danh hiệu thường | 36 | theo chữ | NhanVat 31, `a9e6a0` |
| Danh hiệu cá nhân | 48 đến 70 cả hoạ tiết | theo chữ | NhanVat 31 |
| Quan hàm | 38 (Trí Sự) đến 110 (Hoàng Đế, gồm vương miện) | theo chữ, thêm khí hai bên | hình dựng từ font Title |
| Quái: thanh thường, tinh anh, boss | 20, 20, 44 | 140, 180, 220 | cấp BangHoi 23, tên NhanVat 31 |
| NPC: tên, chức | 38, 30 | theo chữ | NhanVat 31, BangHoi 23 |
| Đồ rơi | 30 đến 34 | theo chữ | BangHoi 23 |
| Biển bày bán | 42 | chữ 120 đến 300 | BangHoi 23 |
| Bong bóng chat | theo số dòng | chữ tối đa 350 | BangHoi 23 |

Tên biển bày bán dài hơn 300 px sẽ tràn khung, client cần cắt bớt trước khi đưa vào.

**Co giãn.** Khung ngang gồm đầu, đoạn giữa và cuối. Hai đầu giữ nguyên tỉ lệ, đoạn giữa kéo theo chữ. Trong `nhan.json`,
`o` là ô trong atlas, `trai`, `phai` là bề rộng hai đầu, `chu` là lề vùng chữ, `tam` là tâm chữ, `le` là phần quầng sáng
thêm quanh hình, `lan` là lòng thanh. Bong bóng chat là khung chín mảnh, góc `chin`.

**Màu.** Client đưa màu qua `color` và `hp_color`, lớp vẽ không tự đoán quan hệ. Màu trong ảnh thử: bản thân `fff1c9`,
người thường `f4f1e8`, thanh HP `3ddc62`. Đề xuất giữ màu client đang dùng cho đối địch `ff5200` và nguy hiểm `ff52df`;
hai màu này chưa thử trên ảnh. MP là `3d9dff`, máu quái `f2402c`.

## Danh hiệu dùng kiểu nào

| Mã | Danh hiệu | Khung |
|---|---|---|
| 1 đến 3 | Minh Chủ Võ Lâm, Xưng Bá Một Phương, Võ Công Cái Thế | `dh_ca_nhan` đầu rồng |
| 100 đến 111 | Tân nhân vương | `dh_hoa` hoa |
| 112 đến 115 | Quán Quân Liên Đấu | `dh_kiem` kiếm xanh |
| còn lại | | `dh_may` mây vàng |

## Khung vẽ bằng lệnh

Tám khung tài phú từ Xuất Trần đến Chí Tôn và ba khung danh hiệu kiếm, hoa, mây khai trong `hinh-ve.json`. `dong_goi.py`
vẽ thẳng vào atlas nên không có tệp hình riêng. Siêu Phàm, Vô Song và đầu rồng vẫn dùng hình có sẵn.

| Bậc | Chất liệu, hoạ tiết |
|---|---|
| Xuất Trần, Lăng Tuyệt | đồng, đinh thoi; đồng xanh, ba lá |
| Kinh Thế, Ngự Không | bạc, sóng cuộn; ngọc, cánh lông vũ |
| Hỗn Thiên, Sồ Phượng | bạc tím, trăng khuyết; vàng đỏ, cánh phượng |
| Tiềm Long, Chí Tôn | vàng, sừng rồng và mây; vàng trắng khảm vàng, kim cương |

Chiều cao mỗi khung nằm ở trường `cao` trong `nhan.json`, bằng nửa số px trong atlas.

## Quan hàm

Nằm trên cùng, chỉ có chữ và hiệu ứng, không khung. Bậc cao thì chữ to hơn, nhiều nét khí và hạt hơn.

| Mã | Tên | Kiểu | Lưỡi khí, hạt |
|---|---|---|---|
| 8 | Hoàng Đế | lửa vàng, vương miện | 26, 44 |
| 7 | Thừa Tướng | khí tím, hoa sen, cánh hoa | 16, 14 |
| 6 | Quốc Công | lửa đỏ | 34, 34 |
| 5 | Thượng Khanh | khí lam | 10, 16 |
| 4 | Thiếu Khanh | khí ngọc lục, lá trúc | 7, 7 |
| 3 | Thái Thú | mực trắng ngà, khí hai bên | 5, 6 |
| 2 | Tư Mã | mực trắng, ba nét khí | 0, 0 |
| 1 | Trí Sự | mực xám, gạch chân | 0, 0 |

- **Cách chạy:** mỗi bậc có một lưới dựng một lần lúc dùng đầu tiên. Shader lo toàn bộ chuyển động, lặp mỗi 6 giây; CPU không tính lại hình. Mỗi người có quan hàm tốn một lệnh vẽ.
- **Chữ:** `quan_ham.py` dựng 8 tên thành ảnh khoảng cách, nên đổi tên hay font phải chạy lại. Trường `chu` trong hàng dữ liệu chỉ dùng khi thiếu hình.
- **Màn xuất hiện:** dài 1,3 giây, chạy khi người chơi vừa hiện ra hoặc vừa đổi bậc. Đặt `lop.xuat_hien = false` để tắt. Client cần giữ `id` ổn định, nếu không màn này sẽ chạy lại.
- **Tắt hiệu ứng hoặc thiếu hình:** gọi `nap_quan_ham(null, null, {}, null)`. Quan hàm còn chữ font Title cỡ 34 có viền sáng.
- **Số lần lấy mẫu mỗi điểm ảnh:** ánh nền 1, mỗi nét khí 2, chữ 3, vật trang trí 1, hạt và sao 0. Chỗ nhiều nét khí chồng nhau thì cộng dồn.
- **Vật trang trí:** vương miện, hoa sen, lá trúc vẽ bằng lệnh, khai ở `vat` trong `hinh-ve.json`.

### Hoàng Đế mức đầy đủ

Kiểu dáng là đề xuất, chưa được duyệt. Thêm `day_du = true` vào `quan_ham` của hàng để bật, chỉ có tác dụng với bậc có
khối `day_du` trong `quan-ham.json`. Đề xuất: bật cho nhân vật của mình và người đang chọn, người khác dùng mức nhẹ. Đổi
mức lúc đang hiện không chạy lại màn xuất hiện.

| `quan.bat_lop(i, bat)` | Lớp |
|---|---|
| 0 | Vàng nóng chảy trong chữ, mép dày |
| 1 | Lửa bốc từ mép trên nét chữ |
| 2 | Rồng bay quanh chữ, hai vòng mỗi 12 giây |
| 3 | Hào quang sau vương miện, đá quý lóe |
| 4 | Màn xuất hiện 2,4 giây: cột sáng, đóng từng chữ, sóng và mực văng, rồng lượn, vương miện hạ |
| 5 | Cao trào ở giây 7,5 của mỗi vòng 12 giây |

- **Rồng:** đầu, chân, đuôi là hình vẽ bằng lệnh trong `hinh-ve.json`; thân, vây, râu do shader dựng dọc đường `duong` (x, y, độ sâu). Rồng được vẽ hai lượt, sau chữ và trước chữ, mỗi lượt chỉ tô phần có độ sâu tương ứng.
- **Chỉnh nhanh trong `day_du`:** `dai`, `day`, `co_rong` là cỡ rồng; `nhip` là giây đóng từng chữ; `dinh` là giây cao trào; `mo_net` là độ mờ khí hai bên; `nang` là độ nâng cả cụm để rồng không đè nhãn dưới.
- **Mã shader:** cùng tệp `quan_ham.gdshader`. `quan_ham.gd` chèn `#define DAY_DU` cho mức đầy đủ, mức nhẹ không biên dịch phần này.
- **Số lần lấy mẫu mỗi điểm ảnh:** chữ 5, lửa 12, thân rồng 0, đầu chân đuôi 1. Lửa tự tắt ở khe giữa các chữ và thấp đi khi chữ nhỏ.
- **Đổi chữ của bậc:** chạy lại `quan_ham.py` để có đường cắt từng chữ, rồi sửa `nhip` cho đủ số chữ.

## Shader

Phần này nói về hai shader của khung và chữ. Tham số từng khung đi qua màu vẽ nên không cần tạo material riêng.

| Kênh | Khung | Chữ |
|---|---|---|
| r | số bậc / 32, 0 là đứng yên | như khung |
| g | pha vệt sáng | như khung |
| b | không dùng | (đường chân chữ + 512) / 1024 |
| a | độ mờ | độ mờ |

Bảng bậc gửi một lần khi `nap`: `sang` (màu và độ mạnh vệt sáng), `nhip` (số vòng mỗi giây, độ thở), `tren`, `duoi` (màu
chuyển của chữ), `dai`, `co_chu`. Vì rgb mang tham số nên không đổi `modulate` rgb của lớp, chỉ đổi độ mờ.
Quầng sáng nằm sẵn trong atlas, cỡ và độ đậm ở `muc.hao`. Shader chỉ làm nó thở nên tắt shader vẫn còn quầng.

- **Tắt hiệu ứng:** đưa `null` cho hai shader khi gọi `nap`. Khung và chữ đứng yên, chữ mất màu chuyển.
- **Thiếu shader:** giống như tắt.
- **Thiếu gói hình:** đưa `null` và `{}`. Khung thành ô phẳng, biểu tượng thành chữ. `bac_cua` trả về rỗng, client phải tự đưa `khung` và `chu` của tài phú, quan hàm.

## Nhãn đè nhau

- Nhãn có `uu_tien` cao đứng trước. Đề xuất: bản thân 2, mục tiêu 1, còn lại 0. Bằng nhau thì ai đứng thấp hơn trên màn hình đứng trước.
- Nhãn bị che lùi xuống một trong bốn tầng và mờ đi. Bị ba nhãn đang hiện che lên thì ẩn. Bong bóng chat luôn ở trên cùng.
- Cứ 6 lần `dat` hoặc khi số nhãn đổi thì xếp lại một lần. Độ mờ đổi ngay, chưa có chuyển dần.
- Đám đông quá dày vẫn còn chữ lẫn ở tầng cuối vì chỉ có bốn tầng.

## Số đo

Đo bằng Godot 4.7.2, `gl_compatibility`, llvmpipe trên PC, 50 người chơi đủ nhãn. **Android chưa đo**, kể cả tốc độ tô điểm ảnh của quan hàm.
Các dòng CPU khi di chuyển, khi thanh máu đổi, khi quan hàm xuất hiện của nhãn mới đo lúc PC đang chạy nhiều việc khác; cột client hiện tại đo lúc máy rảnh hơn.

| | Nhãn mới | Client hiện tại |
|---|---|---|
| Lệnh vẽ, 16 người không đè nhau, không quan hàm | 8 | |
| Lệnh vẽ, 50 người đè nhau, không quan hàm | 32 | |
| Thêm 10 người có quan hàm (7 người hiện, 3 bị che nên ẩn) | 39 | |
| Cả 50 người có quan hàm (32 người hiện) | 64 | 450 |
| CPU mỗi khung khi mọi nhãn di chuyển | 0,5 đến 1,1 ms | 1,5 đến 1,7 ms |
| CPU mỗi khung khi mọi thanh máu đổi | 0,9 đến 1,7 ms | |
| CPU mỗi khung khi 10 quan hàm đang xuất hiện | 0,6 đến 1,1 ms | |
| CPU một lần xếp tầng, dồn cục | khoảng 0,45 ms | |
| Dựng 50 nhãn lần đầu | 20 đến 29 ms | |
| Bộ nhớ hình, gồm font | 10,9 MB, trong đó quan hàm khoảng 3,8 MB | 4,9 MB |

Mức đầy đủ của Hoàng Đế so với mức nhẹ, cùng điều kiện trên:

| | Mức nhẹ | Mức đầy đủ |
|---|---|---|
| Lệnh vẽ mỗi người | 1 | 1 |
| Lệnh vẽ, 50 người trong đó 10 có quan hàm, 1 hoặc 2 người đổi mức | 39 | 39 |
| CPU mỗi khung khi mọi nhãn di chuyển | 0,8 ms | 0,7 đến 0,9 ms |
| Lưới | 1.810 đỉnh | 2.388 đỉnh |
| Dựng lưới lần đầu | 3 đến 5 ms | 3 đến 5 ms |
| Tô một nhãn ở cỡ thật, llvmpipe | 2,8 ms | 3,6 ms |
| Bộ nhớ hình | dùng chung | dùng chung, hình rồng thêm khoảng 0,4 MB cho cả hai mức |

Vòng lặp 12 giây của mức đầy đủ: ba khung thử trùng hoàn toàn với khung sau 12 giây.

Vòng lặp quan hàm mức nhẹ: khung đầu và khung sau 6 giây lệch trung bình 0,001/255.

## Client còn thiếu và dữ liệu lệch

Đối chiếu ở client `2f027ed2`:

- Danh hiệu mã 1 hiện "Danh hiệu có thời hạn", trong khi `Title.xml` của server ghi "Minh Chủ Võ Lâm".
- Client thiếu mã 2 "Xưng Bá Một Phương" và mã 3 "Võ Công Cái Thế".
- Cần bổ sung cho từng hàng: `id`, cấp và ngũ hành của quái, phân biệt tinh anh với boss, trạng thái nhiệm vụ của NPC, `uu_tien`.
- Tên bậc giữ theo dữ liệu game, không theo chữ trong concept.
