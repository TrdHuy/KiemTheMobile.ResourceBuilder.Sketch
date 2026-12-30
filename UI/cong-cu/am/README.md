# Âm giao diện

Âm được tính ra từ `cau-hinh/am.yml` của style, không dùng mẫu thu. Cùng cấu hình thì luôn ra cùng byte.

| File | Việc |
|---|---|
| `tong_hop.py` | Bốn loại lớp âm, bộ lọc, đường bao và các phép đo |
| `dung_am.py` | Đọc cấu hình, ghi `asset/am/` |
| `kiem_am.py` | Kiểm như CI: dựng lại so từng byte, độ dài, độ to, độ chói, tiếng tách, độ khác nhau giữa các âm |
| `requirements.txt` | Phiên bản thư viện đã khóa. Khác bản thì `dung_am.py` dừng |

```bash
python -m pip install -r cong-cu/am/requirements.txt
python cong-cu/am/dung_am.py ThuyMac
python cong-cu/am/kiem_am.py ThuyMac
```

Không sửa tay file trong `asset/am/`. Tên âm, nhóm, số biến thể tối thiểu nằm ở `quy-uoc/am.json`, dùng chung cho mọi style.

## Client đọc gì

CI đóng `asset/am/` thành `ui/am.zip`, gồm `am.json` và các file WAV mono 48 kHz PCM16. `manifest.json` (seed, số đo, mã băm, nguồn gốc) ở lại repo này.

| Khóa trong `am.<tên>` | Nghĩa |
|---|---|
| `nhom` | Nhóm âm: `nut`, `cua_so`, `ky_nang`, `chien_dau`, `phan_thuong`, `bao_loi` |
| `tep` | Các biến thể. Chọn ngẫu nhiên, tránh lặp file vừa phát |
| `gain_db` | Mức phát. Mọi file đã cùng độ to nên chỉ chỉnh to nhỏ ở đây |
| `toi_da` | Số tiếng cùng lúc nhiều nhất của âm này |
| `cach_ms` | Hai lần phát cách nhau ít nhất chừng này, gần hơn thì bỏ |
| `lech_cao_do` | Biên đổi tốc độ phát ngẫu nhiên. `0.03` là từ 0,97 đến 1,03 |

## Cấu hình `am.yml`

Thời gian tính bằng ms, mức bằng dB, tần số bằng Hz.

| Khóa của một âm | Nghĩa |
|---|---|
| `seed`, `bien_the` | Số gốc cho mọi giá trị ngẫu nhiên, số biến thể (tối đa 5) |
| `lech` | Biến thể khác nhau tới đâu: `cao_do` (cent), `muc` (dB từng lớp), `nhip` (tỉ lệ thời điểm bắt đầu) |
| `dai` | Khoảng độ dài cho phép. Dài hơn thì bị cắt êm, ngắn hơn thì `kiem_am.py` báo lỗi |
| `cat_tram`, `cat_cao` | Lọc bỏ phần dưới và phần trên tần số này |
| `bao_hoa` | Thêm bồi âm, để loa nhỏ vẫn nghe được âm trầm |
| `choi` | Thông số phát ghi vào `am.json` |

Mỗi lớp trong `lop` có `loai`, `muc` (đỉnh của lớp), `cham` (bắt đầu trễ) và:

| `loai` | Dùng cho | Khóa |
|---|---|---|
| `dao_dong` | Âm có cao độ trượt | `tan_so`, `song` (`sin`, `tam_giac`), `chum` (các bản lệch cent, chỉ với `sin`), `bao` |
| `nhieu` | Hơi, gió, giấy | `tan_so`, `q`, `loc` (`dai`, `thap`, `cao`), `bao`, `nham` [nhịp Hz, độ sâu]: độ to rung ngẫu nhiên |
| `cong_huong` | Vật rắn bị gõ | `goc`, `vao`, `lech` (cent từng âm), `mode`: các dòng [tỉ lệ tần số, dB, thời gian tắt] |
| `hat` | Nhiều hạt nhỏ | `so`, `khoang`, `tan_so`, `bao`, `nhat_dan`. Có `q` là hạt nhiễu, không có là chuông li ti |

- `bao` là [vào, giữ, tắt]. Tắt là thời gian giảm 60 dB.
- `tan_so` là một số, hoặc [[ms, Hz], ...] nếu trượt theo thời gian. Với `hat`, đó là khoảng hoặc danh sách tần số.

## Độ to

`do_to` là mức lớn nhất trong cửa sổ 200 ms, trọng số K của ITU-R BS.1770. Cửa sổ ngắn hơn 400 ms của chuẩn vì âm giao diện rất ngắn. Nó cân các âm với nhau tốt hơn đo đỉnh, nhưng không thay được tai người. Chỉnh bằng tai thì sửa `choi.gain`.
