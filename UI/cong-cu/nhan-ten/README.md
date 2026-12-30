# Nhãn trên đầu nhân vật (KiemTheMobile#335)

Bộ hình, shader và lớp vẽ mẫu cho tên, thanh máu, danh hiệu, tài phú, quan hàm, NPC, quái, đồ rơi, biển bày bán và
bong bóng chat. Kiểu chữ tài phú và mức gọn của quan hàm đã được Owner duyệt, các phần khác là đề xuất, chưa được duyệt.

## Tệp

Gói, nằm trong `ThuyMac/asset/nhan-ten/`, đưa lên server:

| Tệp | Dùng để |
|---|---|
| `nhan.png`, `nhan.json` | Atlas, thông số khung, thanh, biểu tượng, cỡ chữ, màu, bậc nào dùng khung nào |
| `nhan-khung.gdshader`, `nhan-chu.gdshader` | Shader của khung và của chữ có hiệu ứng |
| `hieu-ung.json` | Bảng kê gói hiệu ứng, hiện gồm 8 quan hàm và 10 bậc tài phú |
| `*.luoi`, `quan-ham.gdshader`, `chu-gon.gdshader`, `tai-phu.gdshader`, `quan-ham.png`, `tai-phu.png`, `nhieu.png` | Lưới, shader, chữ, vật trang trí và nhiễu mà bảng kê trỏ tới |

Script chép vào client:

| Tệp | Dùng để |
|---|---|
| `hieu_ung.gd` | Phát gói hiệu ứng. Không biết gì về từng hiệu ứng |
| `nhan_lop.gd` | Xếp và vẽ cả cụm nhãn, gọi `hieu_ung.gd`. Chép vào client hoặc viết lại theo cùng cách |

Công cụ chung, chỉ dùng trên máy dựng:

| Tệp | Dùng để |
|---|---|
| `dong_goi.py` | Ghép atlas khung: `python UI/cong-cu/nhan-ten/dong_goi.py UI/ThuyMac` |
| `dung_hieu_ung.py`, `dung_hieu_ung.gd` | Dựng gói hiệu ứng, ghi mã băm rồi nạp thử bằng `hieu_ung.gd`: `python UI/cong-cu/nhan-ten/dung_hieu_ung.py UI/ThuyMac <đường dẫn Godot 4.7>` |
| `hinh.py` | Bộ nét vẽ: nét bút, mây cuộn, cánh, ngọc, vát cạnh, chất liệu |
| `thu.gd` | Cảnh thử bằng Godot, nạp từ gói như client |

Riêng Thủy Mặc:

| Tệp trong `ThuyMac/` | Dùng để |
|---|---|
| `asset/nhan-ten/*.gdshader` | Năm shader. Sửa thẳng ở đây rồi dựng lại gói để cập nhật mã băm |
| `nguon/nhan-ten/dung_luoi.gd` | Lưới và tham số quan hàm: khí, chữ, hạt, vương miện, sen, trúc, rồng |
| `nguon/nhan-ten/luoi_tai_phu.gd` | Lưới và tham số tài phú, `dung_luoi.gd` gọi |
| `nguon/nhan-ten/dung_anh.py` | Chữ dạng khoảng cách, vật trang trí, nhiễu |
| `nguon/nhan-ten/dung_khung.py` | Khung sơn mài, khung và ruột thanh máu |
| `cau-hinh/nhan-ten.json` | Vùng cắt, chiều cao, màu và hiệu ứng từng bậc, bậc nào dùng khung nào |
| `cau-hinh/quan-ham.json` | Chữ, màu, nét khí và mức hiệu ứng của 8 quan hàm |
| `cau-hinh/tai-phu.json` | Chữ, màu, hạt của 10 bậc tài phú |
| `cau-hinh/hinh-ve.json` | Hình dáng 3 khung danh hiệu và các vật trang trí quan hàm |

File mới đặt ở đâu: xem [Đặt file ở đâu](../../README.md#đặt-file-ở-đâu). Sửa `hinh-ve.json` thì chạy cả hai lệnh.
Dựng lại từ cùng nguồn cho ra tệp giống hệt.

## Phần riêng của style

Công cụ tìm ba tệp theo tên cố định trong `UI/<Style>/nguon/nhan-ten/`:

| Tệp | Hàm phải có |
|---|---|
| `dung_khung.py` (tùy chọn) | `khung_ve(style, ch)` trả lần lượt tên, ảnh RGBA, số đo của từng khung. `ch` là `nhan-ten.json`. Không có tệp này thì mọi khung lấy từ hình trong `mon/` |
| `dung_anh.py` | `anh(style)` trả danh sách (tên trong bảng kê, tên tệp, ảnh, có mipmap không) và số liệu cho `dung_luoi.gd` |
| `dung_luoi.gd` | `dung(goi, so_lieu)`, gọi `goi.vat_lieu`, `goi.hieu_ung`, rồi `goi.muc` cho từng mức |

Khung phải đủ các tên mà `nhan_lop.gd` dùng, kể cả `thanh_hp`, `thanh_mp`. Thiếu một khung trong khi vẫn có atlas và shader thì ô đó hiện nền trắng.
Đã thử bằng một style giả ngoài repo, chỉ có một khung và một hiệu ứng: dựng và vẽ được mà không sửa công cụ.

## Ghép vào client

**Vào app một lần:** `hieu_ung.gd`, `nhan_lop.gd` và phần tải gói. **Nằm trong gói, đổi không cần build app:** mọi tệp ở bảng thứ nhất.

```gdscript
# tep: tên tệp -> PackedByteArray, là mọi tệp của gói vừa giải nén. Gọi Lop.duc_ruot(anh, thong_so.khung) trước khi tạo anh_nhan
var dich = func(ten): return Lop.HieuUng.dich(tep[ten].get_string_from_utf8())   # null nếu shader sai
lop.nap(anh_nhan, thong_so, dich.call("nhan-khung.gdshader"), dich.call("nhan-chu.gdshader"), font_nhan_vat, font_bang_hoi, font_title)
await lop.nap_hieu_ung(tep)      # gọi sau nap, lúc đang tải và lop đang hiện
print(lop.hieu.loi)              # vì sao từng phần bị từ chối, rỗng là đủ
lop.dat(nguoi, vat, khac)        # gọi mỗi khung hình
```

`thong_so` là `nhan.json` đã đọc, `anh_nhan` là `nhan.png` có mipmap. Thiếu gì thì đưa `null` hoặc `{}`. Ảnh của gói hiệu ứng do
`hieu_ung.gd` tự đọc từ bytes, không nhập qua Godot. Mỗi hàng cần `id` không đổi và `point` là điểm trên đầu, tính theo canvas của lớp.

| Hàng | Trường |
|---|---|
| `nguoi` | `hp`, `mp` (0 đến 100, -1 là ẩn), `hp_color`, `name`, `color`, `guild`, `title`, `personal`; tùy chọn: `danh_hieu`, `tai_phu`, `quan_ham` (lấy từ `bac_cua`), `pk` (1 đến 4), `doi` (`truong`, `vien`), `chat`, `chat_mo` (0 đến 1), `uu_tien` |
| `vat` | NPC: `bar` = false, `name`, `title`, `nhiem_vu` (`nv_nhan`, `nv_tra`). Quái: `bar` = true, `percent`, `name`, `title`, `cap`, `bac` (rỗng, `tinh_anh`, `boss`), `he` (1 kim, 2 mộc, 3 thủy, 4 hỏa, 5 thổ), `uu_tien` |
| `khac` | `kieu` = `roi`: `name`, `color`, `quy` (true thì có khung). `kieu` = `bien`: `name` |

- `bac_cua("tai_phu", tổng tài phú chia 10.000)`, `bac_cua("quan_ham", mã)`, `bac_cua("danh_hieu", mã)` trả về `khung`, `chu`, `muc`, đưa thẳng vào hàng. Tài phú và quan hàm có sẵn chữ; danh hiệu lấy chữ từ `personal`.
- `tai_phu` có `khung` thì vẽ khung và chữ như gói cũ; `khung` rỗng thì vẽ hiệu ứng tên `muc`, thiếu hiệu ứng thì vẽ chữ có viền.
- `uu_tien`: bản thân 2, người đang chọn 1, còn lại 0. Ngoài thứ tự che nhau, trường này còn quyết định ai giữ hiệu ứng đủ khi đông người.
- Quái có `name` rỗng thì chỉ vẽ thanh máu, cấp và hệ, dùng khi người chơi tắt tên quái.
- Biển bày bán chỉ được vẽ. Client bắt bấm bằng `vung("k" + id)`.
- Bong bóng chat dùng `chat_mo` để mờ dần, client giữ đồng hồ như hiện nay.

### Thêm hoặc sửa hiệu ứng

1. **Đổi màu, chữ, nét khí, nhịp của quan hàm:** sửa `cau-hinh/quan-ham.json`. Đổi cách chuyển động thì sửa `asset/nhan-ten/quan-ham.gdshader`.
2. **Hiệu ứng mới với shader khác hẳn:** đặt shader vào `asset/nhan-ten/`, thêm ảnh vào `dung_anh.py` và lưới vào `dung_luoi.gd` của style. Công cụ ghi lại cả bảng kê nên không sửa tay `hieu-ung.json`.
3. **Gắn vào quan hàm hoặc tài phú:** trong `bac` của `cau-hinh/nhan-ten.json`, trường `khi` là tên hiệu ứng, thay cho `khung`. Khai cùng tên ở `muc` để chữ thay thế có màu.
4. Chạy lệnh dựng, xem bằng `thu.gd`, đẩy gói lên server.

Đã thử một hiệu ứng thứ chín có lưới và shader riêng: chạy được mà không sửa script. Hiệu ứng thử không nằm trong gói.

### Ghép riêng quan hàm trước

Client giữ nhãn hiện tại, chỉ thay ảnh quan hàm. Chỉ cần `hieu_ung.gd`, `hieu-ung.json` và các tệp nó trỏ tới.

```gdscript
var hieu := preload("hieu_ung.gd").new()
hieu.nap(tep)                    # lúc đang tải
await hieu.lam_nong(self)
# mỗi người một Node2D con của nhãn, đặt ở tâm chữ
if hieu.co(ten, muc):            # muc: "nhe" hoặc "day_du"
	var m := hieu.lay(ten, muc)
	var ti: float = m.co * ti_man_hinh          # ti_man_hinh = cao canvas / 1080
	nut.position = Vector2(0, mep_duoi - m.nang * ti)
	nut.material = hieu.vat_lieu[m.vat_lieu].vl
	RenderingServer.canvas_item_clear(nut.get_canvas_item())
	hieu.ve(nut.get_canvas_item(), ten, muc, Transform2D(0, Vector2(ti, ti), 0, Vector2.ZERO), tien, pha)
else:
	pass                         # vẽ chữ như cũ
```

- `ten` là mã trong gói: `tri_su`, `tu_ma`, `thai_thu`, `thieu_khanh`, `thuong_khanh`, `quoc_cong`, `thua_tuong`, `hoang_de`. Bảng mã quan hàm sang tên nằm ở `bac.quan_ham` của `nhan.json`.
- `tien` là số giây từ lúc hiện chia cho `m.hien`, chặn ở 1. Chỉ cần vẽ lại trong lúc `tien` còn dưới 1.
- `pha` là số riêng của từng người trong 0..1, để cả đám đông không chạy cùng nhịp. Lúc bắt đầu xuất hiện lấy `hieu.pha_dau(ten, muc, gio, pha)`.
- Gọi `hieu.dat_gio(gio)` mỗi khung hình, `gio` là đồng hồ giây của client.

### Vẫn phải build lại app

- Thứ tự và khoảng cách các dòng nhãn, vị trí tài phú, PK, đội; cách nhãn đè nhau và độ mờ từng tầng.
- Thêm trường dữ liệu mới, dòng mới, kiểu chữ thứ tư, hoặc khung ghép theo cách khác (ngoài ba mảnh và chín mảnh).
- Màu viền chữ thường, kích thước bong bóng chat và biển bày bán, và các bảng dự phòng khi thiếu gói.
- Đổi định dạng gói, tức tăng `phien_ban`.

Đổi được bằng gói: chữ, màu, hiệu ứng của từng bậc tài phú, khung và màu danh hiệu, khoảng mã danh hiệu, tên và mốc của bậc, chiều cao khung, bề rộng thanh, cỡ chữ,
màu chữ mặc định. Khung cao hơn nhiều so với hiện nay thì vẫn phải sửa khoảng cách dòng trong app. Tối đa 31 mục `muc`.

### Đẩy gói

`ui_godot_export.py` của CI đóng `ui.json`, hình trong `mon/` và mọi tệp nằm cạnh `ui.json` vào `ui/nhan-ten.zip`, tệp đi kèm giữ nguyên từng
byte. Client vẫn cần phần tải và nạp gói này.

## Gói hiệu ứng

`hieu-ung.json`:

| Trường | Ý nghĩa |
|---|---|
| `phien_ban` | Phiên bản định dạng, hiện là 1. Số khác thì script từ chối cả gói |
| `anh.<tên>` | `tep`, `byte`, `sha256`, `co` (rộng, cao), `mipmap`. PNG hoặc WebP không mất dữ liệu |
| `vat_lieu.<tên>` | `shader` (tệp), `bien_the` (danh sách `#define` thêm vào sau dòng đầu), `hinh` (ảnh gắn vào `TEXTURE`), `dong_ho` (uniform nhận giờ và chu kỳ, bỏ trống nếu dùng `TIME`), `uniform` |
| `vat_lieu.<tên>.uniform.<tên>` | `kieu` là `float`, `vec4`, `vec4[]` hoặc `anh`, và `gia_tri`. Phải khai đủ mọi uniform của shader |
| `hieu_ung.<tên>.chu` | Chữ thay thế. `nhan_lop.gd` dùng chữ của hàng dữ liệu trước |
| `hieu_ung.<tên>.muc.<mức>` | `luoi` (tệp), `vat_lieu`, `ma` (số 0..1 gửi cho shader), `co` (nhân ra px trên khung 2230x1080), `nang` (từ mép dưới tới gốc lưới), `vung` (các ô chiếm chỗ), `hien` (giây xuất hiện), `chu_ky` (giây một vòng, chỉ để ghi nhớ); tùy chọn `gom` |

`co`, `nang`, `vung` của lưới tính theo đơn vị lưới. Mức `nhe` là bắt buộc, `day_du` và `gon` là tùy chọn. Mỗi vật liệu là một mẻ vẽ riêng nên cố dùng chung, tối đa 16.

`gom` = true: lưới chỉ là một ô bốn đỉnh và shader không đọc `CUSTOM0`, `CUSTOM1`. Script vẽ mức này bằng ô chữ nhật, Godot gom mọi người dùng chung
vật liệu vào một lệnh vẽ. Script cũ không biết trường này thì vẽ bằng lưới, hình như nhau. `gon` phải cùng `co`, `nang` và toạ độ chữ với `nhe`, vật liệu của nó
khai trước vật liệu của `nhe` để nằm dưới lúc mờ chéo.

Màu vẽ gửi cho shader: r là tiến độ xuất hiện, g là pha, b là `ma`, a là độ mờ.

Tệp `.luoi`, little-endian, không có mã chạy được:

| Phần | Kiểu |
|---|---|
| Dấu `HLU1`, số đỉnh n, số chỉ số k | 3 số nguyên 32 bit |
| Hộp bao x, y, rộng, cao | 4 float 32 bit |
| Đỉnh, UV, `CUSTOM0`, `CUSTOM1` | lần lượt 2n, 2n, 4n, 4n float 32 bit |
| Chỉ số tam giác | k số nguyên 32 bit |

**Khi dữ liệu hỏng.** Script kiểm cỡ tệp, mã băm, kiểu và số lượng uniform, định dạng lưới, chỉ số không vượt số đỉnh. Sai thì bỏ mọi hiệu ứng
dùng tệp đó, phần còn lại vẫn chạy; `co()` trả về false và nhãn dùng chữ. Tám quan hàm chung ảnh và shader, nên hỏng ảnh hay shader là cả tám về chữ; mười bậc tài phú cũng vậy. Mã băm chỉ phát hiện tệp hỏng, không chứng minh nguồn gốc: client phải tải gói
qua kênh tin cậy.

**Khi shader lỗi.** Godot không báo lỗi qua giá trị trả về, nên script làm hai bước:

1. Sai cú pháp: `dich()` gài thêm một uniform rồi xem nó có trong danh sách uniform không. Không có thì shader bị từ chối.
2. Đúng cú pháp nhưng máy không dịch được: `lam_nong()` vẽ thử từng hiệu ứng vào khung nhỏ và đọc lại. Không ra hình thì bỏ hiệu ứng.

Client tự lo: gọi `lam_nong` lúc đang tải (`nap_hieu_ung` đã gọi sẵn), ghi `loi` vào nhật ký, giữ gói cũ để lùi về nếu gói mới có lỗi. Shader ra
hình sai màu, hoặc làm máy quá chậm, thì script không phát hiện được. `nhan-khung` và `nhan-chu` chỉ có bước 1.

## Font

| Font | Dùng cho | Cỡ |
|---|---|---|
| `ChiTangBong-NhanVat` | Tên người chơi, NPC, quái; danh hiệu; tài phú khi thiếu hiệu ứng | 31 |
| `ChiTangBong-BangHoi` | Bang hội, chức vụ, chức năng NPC, cấp quái, số PK, đồ rơi, biển bày bán, bong bóng chat | 23 |
| `ChiTangBong-Title` | Chữ quan hàm trong `quan-ham.png`, và chữ quan hàm khi thiếu hình (cỡ 34) | |

Hai font đầu dựng theo bảng chữ CTB NhanVat và CTB BangHoi trong concept của #335, dùng chung bộ nét gốc `nguon/net-goc-nhan-ten/`.
BangHoi được gọt nét mảnh hơn. Chữ số trong hai font này không cùng bề rộng, nên không dùng cho cột số. Sửa cỡ thì sửa `kieu` trong `cau-hinh/nhan-ten.json`.

## Vị trí và cỡ

Tính trên khung hình 2230x1080, lớp vẽ tự co theo cỡ màn hình. Người chơi xếp từ dưới lên, bắt đầu cách `point` 43 px:

| Phần | Cao | Rộng | Chữ |
|---|---|---|---|
| Thanh MP, thanh HP | 16, 20 | 170 | |
| Tài phú (bên trái thanh, cách 14) | chữ hoa 21, lửa và điện vượt lên tối đa một nửa | 64 đến 90 | hình dựng từ font NhanVat, cỡ 30 |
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
thêm quanh hình, `lan` là lòng thanh. Bong bóng chat là khung chín mảnh, góc `chin`. `cao` là chiều cao lúc hiện, khai bằng `hien` trong cấu hình.
Ruột thanh ôm đúng lòng khung (KiemTheMobile#425): trước khi tạo ảnh có mipmap, client gọi `Lop.duc_ruot(anh, thong_so.khung)`. Hàm này tìm vùng tối liền với
giữa khung, cắt `ruot` và `bong` theo vùng đó rồi ghi thêm vào đáy ảnh, nên khung thanh mới không cần vẽ ruột riêng. Viền phải sáng hơn lòng và khép kín.
Không gọi thì ruột là hình chữ nhật theo `lan`.
`manh` là ô [x, y, rộng, cao] ôm sát hình trong từng đoạn, do `dong_goi.py` đo; lớp vẽ chỉ tô phần này. Thiếu `manh` thì tô cả ô.

**Màu.** Client đưa màu qua `color` và `hp_color`, lớp vẽ không tự đoán quan hệ. Các màu còn lại ở `mau` trong `cau-hinh/nhan-ten.json`. Màu trong ảnh thử: bản thân `fff1c9`,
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

Ba khung danh hiệu kiếm, hoa, mây khai trong `hinh-ve.json`. `dong_goi.py`
vẽ thẳng vào atlas nên không có tệp hình riêng. Đầu rồng dùng hình có sẵn.

Chiều cao mỗi khung nằm ở trường `cao` trong `nhan.json`, bằng nửa số px trong atlas.

## Tài phú

Nằm bên trái thanh máu, chỉ có chữ và hiệu ứng, không khung. Màu theo nhóm bậc của game.

| Mốc | Bậc | Màu | Hiệu ứng |
|---|---|---|---|
| 600 | Siêu Phàm | ghi bạc | ánh sáng lướt |
| 1.000 | Xuất Trần | xanh lá sáng | hạt bay hai bên |
| 1.500 | Lăng Tuyệt | xanh lục bảo | sương giá lan, tinh thể lóe |
| 3.000 | Kinh Thế | xanh da trời | tia sét |
| 6.000 | Ngự Không | xanh dương đậm | gió lướt, nét gợn |
| 12.000 | Hỗn Thiên | tím chàm | dải sao |
| 24.000 | Sồ Phượng | tím rực | dải sao tông tím hồng, lửa tím hồng |
| 60.000 | Tiềm Long | đỏ cam | vảy ánh vàng, lửa vàng đỏ |
| 120.000 | Chí Tôn | hồng ngọc | dung nham vàng chảy trong chữ, lửa đỏ vàng |
| 300.000 | Vô Song | vàng tươi | điện tóe ngẫu nhiên từ viền chữ |

- **Ở đâu:** màu, hạt, số khe điện ở `cau-hinh/tai-phu.json`; chuyển động ở `asset/nhan-ten/tai-phu.gdshader`; lưới ở `nguon/nhan-ten/luoi_tai_phu.gd`; ảnh chữ do `dung_anh.py` dựng.
- **Chi phí:** mười bậc chung một shader và một ảnh. Mỗi người có tài phú tốn một lệnh vẽ, lưới 4 đến 296 đỉnh.
- **Không cùng nhịp:** pha của từng nhãn lấy từ `id`, điện của Vô Song dùng pha đó làm hạt giống. Các bậc khác lặp mỗi 6 giây, điện thì không lặp.
- **Thiếu gói hoặc gói hỏng:** còn chữ NhanVat 31 có viền, màu lấy từ `muc` cùng tên trong `nhan-ten.json`. Đổi màu bậc thì sửa cả hai tệp cấu hình.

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

- **Cách chạy:** mỗi bậc có một lưới dựng sẵn trong gói. Shader lo toàn bộ chuyển động, lặp mỗi 6 giây; CPU không tính lại hình. Mỗi người có quan hàm tốn một lệnh vẽ.
- **Chữ:** `dung_anh.py` dựng 8 tên thành ảnh khoảng cách, nên đổi tên hay font phải chạy lại. Trường `chu` trong hàng dữ liệu chỉ dùng khi thiếu hình.
- **Màn xuất hiện:** dài 1,3 giây, chạy khi người chơi vừa hiện ra hoặc vừa đổi bậc. Đặt `lop.xuat_hien = false` để tắt. Client cần giữ `id` ổn định, nếu không màn này sẽ chạy lại.
- **Tắt hiệu ứng hoặc thiếu gói:** gọi `nap_hieu_ung({})`. Quan hàm còn chữ font Title cỡ 34 có viền sáng.
- **Số lần lấy mẫu mỗi điểm ảnh:** ánh nền 1, mỗi nét khí 2, chữ 3, vật trang trí 1, hạt và sao 0. Chỗ nhiều nét khí chồng nhau thì cộng dồn.
- **Vật trang trí:** vương miện, hoa sen, lá trúc vẽ bằng lệnh, khai ở `vat` trong `hinh-ve.json`.

### Khi đông người

Bản thân, người đang chọn (`uu_tien` lớn hơn 0) và 8 người có quan hàm gần bản thân nhất giữ hiệu ứng đủ. Những người còn lại dùng mức `gon`:
chỉ có chữ màu bậc, viền và ánh sáng mỏng, đứng yên. Không ai có `uu_tien` 2 thì tính từ giữa màn hình. Từ 8 người trở xuống thì không ai dùng mức `gon`.
Tài phú không đổi. Kiểu dáng mức `gon` đã được Owner duyệt.

Số liệu ở `dong_nguoi` trong `cau-hinh/nhan-ten.json`, chạy `dong_goi.py` để đưa vào `nhan.json`:

| Trường | Ý nghĩa |
|---|---|
| `so` | Số người giữ hiệu ứng đủ |
| `gan_hon` | Phải gần hơn từng này phần mới giành được chỗ, để hai người đứng xấp xỉ nhau không đổi qua đổi lại |
| `cho` | Mỗi người đổi mức cách nhau ít nhất mấy giây |
| `mo` | Chuyển mức mờ dần mấy giây |

- `nhan_lop.gd` chọn mức cho mọi hiệu ứng ở vị trí quan hàm có mức `gon`, không theo tên bậc. Gói không có mức này thì vẫn dùng `nhe`.
- Xét lại cùng nhịp với việc xếp tầng. Nhãn đang ẩn không chiếm chỗ; khi nó hiện lại, số người đủ hiệu ứng có thể là 9 trong tối đa khoảng một giây.
- Client không phải truyền thêm trường nào ngoài `uu_tien` đã có.

### Hoàng Đế mức đầy đủ

Kiểu dáng là đề xuất, chưa được duyệt. Thêm `day_du = true` vào `quan_ham` của hàng để bật, chỉ có tác dụng với bậc có
khối `day_du` trong `quan-ham.json`. Đề xuất: bật cho nhân vật của mình và người đang chọn, người khác dùng mức nhẹ. Đổi
mức lúc đang hiện không chạy lại màn xuất hiện.

| Lớp | Nội dung |
|---|---|
| 0 | Vàng nóng chảy trong chữ, mép dày |
| 1 | Lửa bốc từ mép trên nét chữ |
| 2 | Rồng bay quanh chữ, hai vòng mỗi 12 giây |
| 3 | Hào quang sau vương miện, đá quý lóe |
| 4 | Màn xuất hiện 2,4 giây: cột sáng, đóng từng chữ, sóng và mực văng, rồng lượn, vương miện hạ |
| 5 | Cao trào ở giây 7,5 của mỗi vòng 12 giây |

Tắt lớp nào thì ghi số của lớp đó vào `tat` trong `day_du`, ví dụ `"tat": [1]`, rồi dựng lại gói.

- **Rồng:** đầu, chân, đuôi là hình vẽ bằng lệnh trong `hinh-ve.json`; thân, vây, râu do shader dựng dọc đường `duong` (x, y, độ sâu). Rồng được vẽ hai lượt, sau chữ và trước chữ, mỗi lượt chỉ tô phần có độ sâu tương ứng.
- **Chỉnh nhanh trong `day_du`:** `dai`, `day`, `co_rong` là cỡ rồng; `nhip` là giây đóng từng chữ; `dinh` là giây cao trào; `mo_net` là độ mờ khí hai bên; `nang` là độ nâng cả cụm để rồng không đè nhãn dưới.
- **Mã shader:** cùng tệp `quan-ham.gdshader`. Bảng kê ghi biến thể `DAY_DU` cho mức đầy đủ, mức nhẹ không biên dịch phần này.
- **Số lần lấy mẫu mỗi điểm ảnh:** chữ 5, lửa 12, thân rồng 0, đầu chân đuôi 1. Lửa tự tắt ở khe giữa các chữ và thấp đi khi chữ nhỏ.
- **Đổi chữ của bậc:** chạy lại `dung_hieu_ung.py` để có đường cắt từng chữ, rồi sửa `nhip` cho đủ số chữ.

## Shader

Phần này nói về hai shader của khung và chữ. Khung không khai `muc` thì đứng yên, vẽ ở lớp riêng không qua shader. Tham số từng khung đi qua màu vẽ nên không cần tạo material riêng.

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
- **Thiếu gói hình:** đưa `null` và `{}`. Khung thành ô phẳng, biểu tượng thành chữ. `bac_cua` trả về rỗng, client phải tự đưa `chu` của tài phú, quan hàm; thêm `mau` nếu muốn tài phú có màu bậc.

## Nhãn đè nhau

- Nhãn có `uu_tien` cao đứng trước. Đề xuất: bản thân 2, mục tiêu 1, còn lại 0. Bằng nhau thì ai đứng thấp hơn trên màn hình đứng trước.
- Nhãn bị che lùi xuống một trong bốn tầng và mờ đi. Bị ba nhãn đang hiện che lên thì ẩn. Bong bóng chat luôn ở trên cùng.
- Cứ 6 lần `dat` hoặc khi số nhãn đổi thì xếp lại một lần. Độ mờ đổi ngay, chưa có chuyển dần.
- Đám đông quá dày vẫn còn chữ lẫn ở tầng cuối vì chỉ có bốn tầng.

## Số đo

Đo bằng Godot 4.7.2, `gl_compatibility`, llvmpipe trên PC, 50 người chơi đủ nhãn. Chưa đo lại trên Android sau khi tài phú đổi sang chữ có hiệu ứng.
Các dòng CPU khi di chuyển, khi thanh máu đổi, khi quan hàm xuất hiện của nhãn mới đo lúc PC đang chạy nhiều việc khác; cột client hiện tại đo lúc máy rảnh hơn.

| | Nhãn mới | Client hiện tại |
|---|---|---|
| Lệnh vẽ, 16 người không đè nhau, không quan hàm | 8 | |
| Lệnh vẽ, 50 người đè nhau, đủ 10 bậc tài phú, không quan hàm | 64 | |
| Thêm 10 người có quan hàm (7 người hiện, 3 bị che nên ẩn) | 71 | |
| Cả 50 người có tài phú và quan hàm (32 người hiện, 8 người mức đủ) | 82 | 450 |
| Cả 50 người có quan hàm, không ai có tài phú | 50 | |
| CPU mỗi khung khi mọi nhãn di chuyển | 0,5 đến 1,1 ms | 1,5 đến 1,7 ms |
| CPU mỗi khung khi mọi thanh máu đổi | 0,9 đến 1,7 ms | |
| CPU mỗi khung khi 10 quan hàm đang xuất hiện | 0,6 đến 1,1 ms | |
| CPU một lần xếp tầng, dồn cục | khoảng 0,45 ms | |
| Dựng 50 nhãn lần đầu | 20 đến 29 ms | |
| Bộ nhớ hình, gồm font | 11,0 MB, trong đó quan hàm khoảng 3,8 MB | 4,9 MB |
| Điểm ảnh tô, 50 người ở 1920x1200, có tài phú: không ai có quan hàm | 4,10 triệu | |
| Như trên, cả 50 người có quan hàm (nếu ai cũng đủ hiệu ứng thì 5,79 triệu) | 3,84 triệu | |
| CPU một lần chọn mức hiệu ứng, 0, 10, 50 quan hàm | 0,02, 0,03, 0,1 đến 0,17 ms | |

Tài phú là phần tốn lệnh vẽ nhất: mỗi người hiện ra thêm một lệnh, vì mỗi hiệu ứng là một lưới riêng.

Mức đầy đủ của Hoàng Đế so với mức nhẹ, cùng điều kiện trên:

| | Mức nhẹ | Mức đầy đủ |
|---|---|---|
| Lệnh vẽ mỗi người | 1 | 1 |
| Lệnh vẽ, 50 người trong đó 10 có quan hàm, 1 hoặc 2 người đổi mức (không tính tài phú) | 35 | 35 |
| CPU mỗi khung khi mọi nhãn di chuyển | 0,8 ms | 0,7 đến 0,9 ms |
| Lưới | 1.810 đỉnh | 2.388 đỉnh |
| Dựng lưới | sẵn trong gói | sẵn trong gói |
| Tô một nhãn ở cỡ thật, llvmpipe | 2,8 ms | 3,6 ms |
| Bộ nhớ hình | dùng chung | dùng chung, hình rồng thêm khoảng 0,4 MB cho cả hai mức |

Nạp gói hiệu ứng khi mới có 8 quan hàm (13 tệp), đo lúc PC đang chạy nhiều việc khác và đã tắt bộ nhớ đệm shader của trình điều khiển:

| | |
|---|---|
| Cỡ gói | 1,19 MB không nén, 0,68 MB khi nén zip |
| Đọc và kiểm gói, dựng lưới, nạp ảnh | 38 đến 80 ms |
| Vẽ thử và biên dịch shader (`lam_nong`) | 1,7 giây trên llvmpipe |
| Khung hình đầu có quan hàm, không vẽ thử trước: mức nhẹ, mức đầy đủ | 316 đến 379 ms, 886 đến 908 ms |
| Khung hình đầu có quan hàm, đã vẽ thử trước | 7 đến 26 ms |

Bản nạp từ gói và bản dựng lưới trong app trước đó cho hình trùng từng điểm ảnh ở 47 ảnh: 8 quan hàm mức nhẹ, Hoàng Đế mức đầy đủ cả màn
xuất hiện và cao trào, 50 người, cảnh game, lúc tắt shader và lúc thiếu gói.

Vòng lặp 12 giây của mức đầy đủ: ba khung thử trùng hoàn toàn với khung sau 12 giây.

Vòng lặp quan hàm mức nhẹ: khung đầu và khung sau 6 giây lệch trung bình 0,001/255.

## Client còn thiếu và dữ liệu lệch

Đối chiếu ở client `2f027ed2`:

- Danh hiệu mã 1 hiện "Danh hiệu có thời hạn", trong khi `Title.xml` của server ghi "Minh Chủ Võ Lâm".
- Client thiếu mã 2 "Xưng Bá Một Phương" và mã 3 "Võ Công Cái Thế".
- Cần bổ sung cho từng hàng: `id`, cấp và ngũ hành của quái, phân biệt tinh anh với boss, trạng thái nhiệm vụ của NPC, `uu_tien`.
- Tên bậc giữ theo dữ liệu game, không theo chữ trong concept.
