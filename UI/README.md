# Bộ giao diện trong game

Mỗi style là một thư mục riêng. Công cụ và quy ước tên món dùng chung cho mọi style, theo KiemTheMobile#315.

## Đặt file ở đâu

Hỏi một câu: **làm một style khác thì file này có phải viết lại không?** Có thì đặt ở `UI/<Style>/`. Không thì đặt ở `UI/cong-cu/` hoặc `UI/quy-uoc/`.

| Loại file | Chỗ đặt | Ví dụ |
|---|---|---|
| Hình client dùng | `<Style>/asset/<nhóm>/mon/` | `ThuyMac/asset/nhan-ten/mon/dh_ca_nhan.png` |
| Font | `<Style>/asset/font/` | `ThuyMac/asset/font/ChiTangBong-Title.ttf` |
| Âm giao diện | `<Style>/asset/am/`, do `dung_am.py` dựng từ `cau-hinh/am.yml` | `ThuyMac/asset/am/jade_click_1.wav` |
| Shader | `<Style>/asset/<nhóm>/` | `ThuyMac/asset/nhan-ten/quan-ham.gdshader` |
| File do công cụ dựng ra cho client | `<Style>/asset/<nhóm>/` | `ThuyMac/asset/nhan-ten/hoang-de-nhe.luoi`, `hieu-ung.json` |
| Code dựng lưới, dựng ảnh riêng của thiết kế | `<Style>/nguon/<nhóm>/` | `ThuyMac/nguon/nhan-ten/dung_luoi.gd` |
| Cấu hình, màu, cỡ, nhịp | `<Style>/cau-hinh/` | `ThuyMac/cau-hinh/quan-ham.json` |
| Concept, tấm gốc, nét gốc | `<Style>/nguon/` | `ThuyMac/nguon/net-goc-nhan-ten/` |
| Ảnh để người xem | `<Style>/xem/` | `ThuyMac/xem/font-nhan-ten.png` |
| Công cụ chung: cắt, đóng gói, kiểm | `cong-cu/` | `cong-cu/nhan-ten/dung_hieu_ung.py` |
| Code chép vào app | `cong-cu/<nhóm>/` | `cong-cu/nhan-ten/hieu_ung.gd` |
| Tên món, bảng màn, tên âm | `quy-uoc/` | `quy-uoc/mon.json`, `quy-uoc/am.json` |

- **Mỗi file nguồn chỉ có một bản.** Shader sửa thẳng ở `asset/` của style; công cụ chỉ đọc, không chép.
- Không sửa tay file do công cụ dựng ra. Sửa cấu hình hoặc phần riêng của style rồi dựng lại.
- Code trong `cong-cu/` nhận style qua đối số, không ghi tên style.
- `kiem.py` chặn shader, lưới, ảnh, font, âm và tên style nằm trong `cong-cu/`. CI chạy phép kiểm này.

**Thêm một style mới:** làm theo mục [Thêm style mới](#thêm-style-mới). Không sửa `cong-cu/`.

**Thêm một hiệu ứng mới cho nhãn tên:**

1. Đặt shader vào `<Style>/asset/nhan-ten/`.
2. Thêm phần dựng ảnh và lưới vào `<Style>/nguon/nhan-ten/`, số liệu vào `<Style>/cau-hinh/`.
3. Chạy `dung_hieu_ung.py`, xem bằng `thu.gd`. Chi tiết ở [README nhãn tên](cong-cu/nhan-ten/README.md).

## Thư mục

| Thư mục | Nội dung |
|---|---|
| `cong-cu/` | Code dùng chung: vẽ tấm, cắt món, kiểm, vẽ bảng xem, font, icon ứng dụng, màn mẫu Godot, nhân vật chuyển động |
| `quy-uoc/` | `mon.json`: tên món theo nhóm. `man.json`: món dùng cho từng màn 1 đến 141, bản đọc nhanh là [BANG-MAN.md](quy-uoc/BANG-MAN.md). `am.json`: tên âm, nhóm và chỗ dùng |
| [`ThuyMac/`](ThuyMac/README.md) | Style Thủy Mặc |

Trong mỗi style:

| Thư mục | Nội dung | Client dùng |
|---|---|---|
| `asset/<nhóm>/` | `mon/` là hình, `ui.json` là thông số | Có |
| `asset/font/` | Font khai trong `bo.json`: `Title`, `Text`, và hai font nhãn tên `NhanVat`, `BangHoi` nếu có | Có |
| `asset/nhan-vat-dong/` | Dữ liệu nhân vật chuyển động, xem [README](cong-cu/nhan-vat-dong/README.md) | Có |
| `asset/icon/` | Icon ứng dụng, `xuat/` là file đủ cỡ cho Android | Trong bản cài |
| `asset/chuyen-dong/` | Shader và thông số chuyển động giao diện, xem [README](cong-cu/chuyen-dong/README.md) | Có, khi đã duyệt |
| `asset/nhan-ten/` | Gói nhãn trên đầu nhân vật: atlas, shader, lưới, bảng kê, xem [README](cong-cu/nhan-ten/README.md) | Có |
| `asset/am/` | Âm giao diện, nếu có, xem [README](cong-cu/am/README.md) | Có |
| `cau-hinh/` | Cấu hình của style | Không |
| `nguon/` | Tấm gốc, concept, nét chữ gốc, mô tả chuyển động nhân vật, code dựng riêng của style | Không |
| `xem/` | Bảng xem từng nhóm, `man/` là ảnh màn mẫu | Không |

## Thêm style mới

Ví dụ `UI/NewStyle`. Không phải sửa `cong-cu/`, CI tự kiểm mọi thư mục có `cau-hinh/bo.json`.

1. Đặt hình vào `asset/<nhóm>/mon/<tên>.png`, tên lấy từ `quy-uoc/mon.json`. Nhóm nào đã khai trong `bo.json` thì phải đủ món.
2. Đặt font `Title` và `Text` vào `asset/font/`.
3. Viết `cau-hinh/bo.json` và `cau-hinh/lap.json`, có thể chép từ `ThuyMac` rồi sửa.
4. Chạy `cat.py` để ghi `ui.json`, `xem.py` để vẽ bảng xem, `kiem.py` để kiểm.

Style có nhãn tên thì thêm:

- `cau-hinh/nhan-ten.json`, shader `nhan-khung`, `nhan-chu` và shader hiệu ứng trong `asset/nhan-ten/`.
- `nguon/nhan-ten/dung_anh.py`, `dung_luoi.gd` nếu có hiệu ứng, `dung_khung.py` nếu có khung vẽ bằng lệnh. Cách viết ở [README nhãn tên](cong-cu/nhan-ten/README.md#phần-riêng-của-style).

Style có âm thì thêm `cau-hinh/am.yml` rồi chạy `dung_am.py`, xem [README âm](cong-cu/am/README.md).

Muốn vẽ bằng `gen.py` thì thêm `cau-hinh/tam/<nhóm>.json`. Khi đó `cat.py` cắt hình từ tấm trong `nguon/tam/` thay cho bước 1. Workflow đưa UI sang Godot hiện chỉ xuất `ThuyMac`.

| File | Khóa |
|---|---|
| `bo.json` | `ten`, `schema`, `nhom` (các nhóm style có), `font` (kiểu font và tên file, `ho` là họ font, `so_khong_deu` là các font có chữ số không cùng bề rộng), `mau_chu`; `ve` (ảnh mẫu và câu tả phong cách) chỉ cần khi dùng `gen.py`; `icon` chỉ cần khi có nhóm `icon` |
| `khoi.json` | Chỉ cần khi muốn client nhận món có khối nổi: viền vát, ánh kim, bóng đổ. `loai` là tham số theo nhóm, `mon` ghi món nào thuộc nhóm nào, `muc` là các độ đậm. Hình trong `asset/` luôn là bản phẳng; CI đóng gói sang Godot mới thêm khối, theo mức ghi ở `dung`, trống thì để phẳng. Đổi mức chỉ cần sửa `dung` |
| `font.json` | Chỉ cần khi dựng font bằng `dung_font.py`: tham số của từng font, khóa và giá trị mặc định ghi ở đầu script. `theo`: lấy tham số của font khác rồi ghi đè. Font có khóa `tu` thì không dựng từ nét gốc mà từ font có sẵn trong `nguon/`, xem [Dựng từ font có sẵn](#dựng-từ-font-có-sẵn) |
| `lap.json` | `co`: cạnh dài nhất khi xuất, dòng sau đè dòng trước. `lat`: lề 9-slice theo tỉ lệ cạnh trái, trên, phải, dưới. `quang`: món có quầng sáng ngoài thân. `khung`: món phải đúng cỡ rộng, cao cho trước; `cat.py` giữ cả phần mép mờ và đặt món giữa khung. `nhan`: nhóm hình nhãn dán, gồm độ dày viền theo tỉ lệ cạnh và màu viền; `cat.py` đặt hình vào khung vuông rồi thêm viền |
| `tam/<nhóm>.json` | Từng tấm: `kho` khổ ảnh, `luoi` cột và hàng, `ghi` câu thêm cho cả tấm (`@tên` lấy từ `ghi_chung`), `mon` tên và mô tả món theo thứ tự đọc. Tấm sau đè hình cùng tên của tấm trước. Khóa `ve` ở đầu file thay `ve` của `bo.json` cho riêng nhóm |
| `chu.json` | Chỉ cần khi có món mang chữ. `kieu`: màu chữ, màu viền, độ dày viền. `tam`: mỗi dòng gồm chữ, tâm x, tâm y, cao, rộng tối đa (tỉ lệ theo khung bao của món) và kiểu. Nền trống ở `nguon/tam-trong/` |

## Lệnh

Chạy trong `UI/`. Cần Python có `pillow`, `numpy`, `scipy`, `fonttools`; dựng font cần thêm `potrace`. Bỏ tên nhóm thì chạy cả style.

```bash
python cong-cu/gen.py ThuyMac nhan-vat/ngu_hanh --lai   # vẽ lại một tấm bằng Codex CLI, tốn quota
python cong-cu/gen.py ThuyMac hud/nen_man_chinh --lai --kem phac-thao.png   # gửi thêm ảnh tham khảo, che tên người chơi trước
python cong-cu/ghep_chu.py ThuyMac                      # ghép chữ, số lên tấm nền trống theo chu.json, chạy trước cat.py
python cong-cu/cat.py ThuyMac nhan-vat                  # cắt tấm thành món và ghi ui.json
python cong-cu/xem.py ThuyMac nhan-vat                  # vẽ bảng xem
python cong-cu/khoi.py ThuyMac --muc vua --ra <thư mục> # xem thử một mức khối nổi, ghi ra ngoài repo
python cong-cu/icon.py ThuyMac                          # ghép icon ứng dụng đủ cỡ
python cong-cu/kiem.py ThuyMac                          # kiểm món như CI
python cong-cu/font/dung_font.py ThuyMac NhanVat        # dựng một font từ nét gốc, bỏ tên thì dựng tất cả
python cong-cu/font/kiem_font.py ThuyMac                # kiểm font như CI
python cong-cu/nhan-ten/dong_goi.py ThuyMac             # ghép atlas khung nhãn tên
python cong-cu/nhan-ten/dung_hieu_ung.py ThuyMac godot  # dựng gói hiệu ứng nhãn tên, godot là đường dẫn Godot 4.7
python cong-cu/am/dung_am.py ThuyMac                    # dựng lại âm giao diện từ cau-hinh/am.yml
python cong-cu/am/kiem_am.py ThuyMac                    # kiểm âm như CI
python cong-cu/bang_man.py                              # ghi lại BANG-MAN.md sau khi sửa quy-uoc/
```

### Dựng từ font có sẵn

`dung_font.py` gọi `doi_font.py` cho font có khóa `tu`. Font nguồn phải có trục độ đậm, giấy phép cho sửa và phát hành lại, để cùng file giấy phép trong `<Style>/nguon/`. Dựng lại ra đúng từng byte. Các khóa, đơn vị font 1000/em:

| Khóa | Ý nghĩa |
|---|---|
| `tu`, `ten_goc`, `giay_phep` | File nguồn trong `nguon/`, tên font nguồn, câu và địa chỉ giấy phép ghi vào font |
| `truc` | Độ đậm lấy từ trục của font nguồn |
| `phong`, `nghieng` | Tỉ lệ phóng, độ nghiêng sau khi dựng |
| `bot_khe`, `them_khe`, `ke_sat`, `cach` | Bớt khe của mỗi chữ cái, khe cộng thêm cho vài dấu câu, mức kéo gần nhiều nhất của một cặp chữ, bề rộng dấu cách |
| `duoi_so`, `phong_so`, `rong_so` | Bộ số lấy trong font nguồn, tỉ lệ phóng thêm, bề rộng chung của mọi chữ số |
| `dong` | Phần trên và dưới chân chữ của một dòng |
| `khe_dau` | Khe nhỏ nhất giữa dấu và chữ đứng trước. Cặp nào chạm (`Kì`, `Vì`, `Yờ`...) thì tự giãn vừa đủ |

- Đổi tên hoặc thêm món trong `quy-uoc/` là đổi cho mọi style và cho client.
- Phiên bản Pillow khác có thể làm vài món lệch rất nhỏ khi cắt lại. Chỉ commit nhóm định sửa.
- `cong-cu/smoke.gd` dựng chín màn mẫu trong project ktmcli bằng Godot 4.7.2. Lệnh chạy ghi ở đầu file.

## Đọc `ui.json`

- `mon.<tên>`: `rong`, `cao` là cỡ ảnh. Phần lớn ảnh lớn gấp đôi cỡ hiện trên khung 2230×1080, nên bật mipmap khi nhập.
- `lat`: lề trái, trên, phải, dưới của 9-slice, tính theo px của ảnh. Món không có `lat` thì giữ nguyên tỉ lệ khi phóng.
- Khi lề trên cộng lề dưới bằng chiều cao ảnh, món chỉ co theo chiều ngang. Thu món theo tỉ lệ `chiều cao cần / cao`, rồi mới kéo rộng.
- `quang`: phần quầng sáng hoặc bóng đổ nằm ngoài thân món. Đặt món rộng ra ngoài ô đúng chừng này để dòng đang chọn cao bằng dòng thường.
- `tb_*` là hình gợi ý cho ô trang bị trống. Đặt độ mờ khoảng 50% để người chơi không nhầm với món đang mặc.
- Bốn nền trong `asset/vao-game/` phóng kín màn hình và cắt phần thừa. Vùng giữa để trống cho logo, biểu mẫu và nhân vật.
- `the_nv*` có ô tròn bên trái để đặt ảnh chân dung cắt tròn.
- `nhan_vat_*` là tranh gốc đứng yên, dùng để dựng `asset/nhan-vat-dong/`. Trong game dùng bản chuyển động; tranh tĩnh chỉ để dự phòng, mép dưới ảnh là gót chân. Đặt chân ở khoảng 78% chiều cao màn hình, cao khoảng 710 px trên khung 1080, thêm bóng elip mờ dưới chân.
- `man.<số màn>`: món dùng cho màn đó, đánh số như trong #315. Bảng đọc nhanh ở [BANG-MAN.md](quy-uoc/BANG-MAN.md). `chung/o_*` nghĩa là mọi món có tên bắt đầu bằng `o_`.
