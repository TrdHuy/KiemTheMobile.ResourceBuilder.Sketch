# Bộ giao diện trong game

Mỗi style là một thư mục chỉ gồm hình và cấu hình. Code và quy ước tên món dùng chung cho mọi style, theo KiemTheMobile#315.

| Thư mục | Nội dung |
|---|---|
| `cong-cu/` | Code dùng chung: vẽ tấm, cắt món, kiểm, vẽ bảng xem, font, icon ứng dụng, màn mẫu Godot, nhân vật chuyển động |
| `quy-uoc/` | `mon.json`: tên món theo nhóm. `man.json`: món dùng cho từng màn 1 đến 141, bản đọc nhanh là [BANG-MAN.md](quy-uoc/BANG-MAN.md) |
| [`ThuyMac/`](ThuyMac/README.md) | Style Thủy Mặc |

Trong mỗi style:

| Thư mục | Nội dung | Client dùng |
|---|---|---|
| `asset/<nhóm>/` | `mon/` là hình, `ui.json` là thông số | Có |
| `asset/font/` | Font khai trong `bo.json`: `Title`, `Text`, và hai font nhãn tên `NhanVat`, `BangHoi` nếu có | Có |
| `asset/nhan-vat-dong/` | Dữ liệu nhân vật chuyển động, xem [README](cong-cu/nhan-vat-dong/README.md) | Có |
| `asset/icon/` | Icon ứng dụng, `xuat/` là file đủ cỡ cho Android | Trong bản cài |
| `cau-hinh/` | Cấu hình JSON của style | Không |
| `nguon/` | Tấm gốc, concept, nét chữ gốc, mô tả chuyển động nhân vật | Không |
| `xem/` | Bảng xem từng nhóm, `man/` là ảnh màn mẫu | Không |

## Thêm style mới

Ví dụ `UI/NewStyle`. Không phải viết hay sửa code, CI tự kiểm mọi thư mục có `cau-hinh/bo.json`.

1. Đặt hình vào `asset/<nhóm>/mon/<tên>.png`, tên lấy từ `quy-uoc/mon.json`. Nhóm nào đã khai trong `bo.json` thì phải đủ món.
2. Đặt font `Title` và `Text` vào `asset/font/`.
3. Viết `cau-hinh/bo.json` và `cau-hinh/lap.json`, có thể chép từ `ThuyMac` rồi sửa.
4. Chạy `cat.py` để ghi `ui.json`, `xem.py` để vẽ bảng xem, `kiem.py` để kiểm.

Muốn vẽ bằng `gen.py` thì thêm `cau-hinh/tam/<nhóm>.json`. Khi đó `cat.py` cắt hình từ tấm trong `nguon/tam/` thay cho bước 1. Workflow đưa UI sang Godot hiện chỉ xuất `ThuyMac`.

| File | Khóa |
|---|---|
| `bo.json` | `ten`, `schema`, `nhom` (các nhóm style có), `font` (kiểu font và tên file, `ho` là họ font, `so_khong_deu` là các font có chữ số không cùng bề rộng), `mau_chu`; `ve` (ảnh mẫu và câu tả phong cách) chỉ cần khi dùng `gen.py`; `icon` chỉ cần khi có nhóm `icon` |
| `font.json` | Chỉ cần khi dựng font bằng `dung_font.py`: tham số của từng font, khóa và giá trị mặc định ghi ở đầu script. `theo`: lấy tham số của font khác rồi ghi đè |
| `lap.json` | `co`: cạnh dài nhất khi xuất, dòng sau đè dòng trước. `lat`: lề 9-slice theo tỉ lệ cạnh trái, trên, phải, dưới. `quang`: món có quầng sáng ngoài thân. `nhan`: nhóm hình nhãn dán, gồm độ dày viền theo tỉ lệ cạnh và màu viền; `cat.py` đặt hình vào khung vuông rồi thêm viền |
| `tam/<nhóm>.json` | Từng tấm: `kho` khổ ảnh, `luoi` cột và hàng, `ghi` câu thêm cho cả tấm (`@tên` lấy từ `ghi_chung`), `mon` tên và mô tả món theo thứ tự đọc. Tấm sau đè hình cùng tên của tấm trước. Khóa `ve` ở đầu file thay `ve` của `bo.json` cho riêng nhóm |
| `chu.json` | Chỉ cần khi có món mang chữ. `kieu`: màu chữ, màu viền, độ dày viền. `tam`: mỗi dòng gồm chữ, tâm x, tâm y, cao, rộng tối đa (tỉ lệ theo khung bao của món) và kiểu. Nền trống ở `nguon/tam-trong/` |

## Lệnh

Chạy trong `UI/`. Cần Python có `pillow`, `numpy`, `scipy`, `fonttools`; dựng font cần thêm `potrace`. Bỏ tên nhóm thì chạy cả style.

```bash
python cong-cu/gen.py ThuyMac nhan-vat/ngu_hanh --lai   # vẽ lại một tấm bằng Codex CLI, tốn quota
python cong-cu/ghep_chu.py ThuyMac                      # ghép chữ, số lên tấm nền trống theo chu.json, chạy trước cat.py
python cong-cu/cat.py ThuyMac nhan-vat                  # cắt tấm thành món và ghi ui.json
python cong-cu/xem.py ThuyMac nhan-vat                  # vẽ bảng xem
python cong-cu/icon.py ThuyMac                          # ghép icon ứng dụng đủ cỡ
python cong-cu/kiem.py ThuyMac                          # kiểm món như CI
python cong-cu/font/dung_font.py ThuyMac NhanVat        # dựng một font từ nét gốc, bỏ tên thì dựng tất cả
python cong-cu/font/kiem_font.py ThuyMac                # kiểm font như CI
python cong-cu/bang_man.py                              # ghi lại BANG-MAN.md sau khi sửa quy-uoc/
```

- Đổi tên hoặc thêm món trong `quy-uoc/` là đổi cho mọi style và cho client.
- Phiên bản Pillow khác có thể làm vài món lệch rất nhỏ khi cắt lại. Chỉ commit nhóm định sửa.
- `cong-cu/smoke.gd` dựng chín màn mẫu trong project ktmcli bằng Godot 4.7.2. Lệnh chạy ghi ở đầu file.

## Đọc `ui.json`

- `mon.<tên>`: `rong`, `cao` là cỡ ảnh. Phần lớn ảnh lớn gấp đôi cỡ hiện trên khung 2230×1080, nên bật mipmap khi nhập.
- `lat`: lề trái, trên, phải, dưới của 9-slice, tính theo px của ảnh. Món không có `lat` thì giữ nguyên tỉ lệ khi phóng.
- Khi lề trên cộng lề dưới bằng chiều cao ảnh, món chỉ co theo chiều ngang. Thu món theo tỉ lệ `chiều cao cần / cao`, rồi mới kéo rộng.
- `quang`: phần quầng sáng nằm ngoài thân món. Đặt món rộng ra ngoài ô đúng chừng này để dòng đang chọn cao bằng dòng thường.
- `tb_*` là hình gợi ý cho ô trang bị trống. Đặt độ mờ khoảng 50% để người chơi không nhầm với món đang mặc.
- Bốn nền trong `asset/vao-game/` phóng kín màn hình và cắt phần thừa. Vùng giữa để trống cho logo, biểu mẫu và nhân vật.
- `the_nv*` có ô tròn bên trái để đặt ảnh chân dung cắt tròn.
- `nhan_vat_*` là tranh gốc đứng yên, dùng để dựng `asset/nhan-vat-dong/`. Trong game dùng bản chuyển động; tranh tĩnh chỉ để dự phòng, mép dưới ảnh là gót chân. Đặt chân ở khoảng 78% chiều cao màn hình, cao khoảng 710 px trên khung 1080, thêm bóng elip mờ dưới chân.
- `man.<số màn>`: món dùng cho màn đó, đánh số như trong #315. Bảng đọc nhanh ở [BANG-MAN.md](quy-uoc/BANG-MAN.md). `chung/o_*` nghĩa là mọi món có tên bắt đầu bằng `o_`.
