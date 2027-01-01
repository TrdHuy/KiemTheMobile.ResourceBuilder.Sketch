# UI Thủy Mặc

Hình và font cho toàn bộ UI trong game của KiemTheMobile#315, dựng theo `nguon/concept/`. Cách đọc `ui.json` và các lệnh ở [UI/README.md](../README.md). Thêm file thì xem [Đặt file ở đâu](../README.md#đặt-file-ở-đâu).

| Nhóm trong `asset/` | Nội dung |
|---|---|
| `icon/` | Icon ứng dụng. Owner chọn `hiep`: lắp các file trong `asset/icon/xuat/hiep/`. `kiem` là phương án không dùng, giữ để tham khảo |
| `vao-game/` | Tranh nhân vật nam, nữ, logo, bốn nền toàn màn hình, thẻ chọn nhân vật, nút giới tính, ô tên |
| `nhan-vat-dong/` | Nhân vật nam, nữ chuyển động cho màn chọn và tạo nhân vật, xem [README](../cong-cu/nhan-vat-dong/README.md) |
| `chan-dung/` | 11 chân dung người chơi, tên trùng `SpriteName` của client (`Male_1`, `Female_1`...) |
| `huong-dan/` | Bàn tay, mũi tên, vòng và khung sáng cho hướng dẫn người mới (KiemTheMobile#437) |
| `nguoi-dan/` | Chân dung tròn của người dẫn chuyện, tên dùng trong [tutorial.json](../huong-dan/README.md) |
| `ky-nang/` | Icon kỹ năng, tên là mã icon của client (`708-1`...). Đủ 269 icon của 12 phái |
| `chung/` | Khung, nền, nút, ô vật phẩm, tab, ô nhập, thanh, biểu tượng dùng ở mọi màn |
| `hud/` | Màn chính: chân dung, thanh máu, bản đồ nhỏ, kỹ năng, menu, PK |
| `nhan-vat/` | Ô trang bị, sân khấu nhân vật, ngũ hành, luyện hóa |
| `che-tao/` | Bảng Kỹ Năng Sống (KiemTheMobile#492): khung góc mây, cảnh núi, đài đá, nút dọc, tab, huy hiệu năm hệ, linh trận. Hình mẫu là `nguon/che-tao/concept.png` |
| `xa-hoi/` | Kênh chat, thư, bạn bè, tổ đội, gia tộc, bang hội |
| `bieu-cam/` | 148 biểu cảm chat 96 px. `bc_<N>` là hình của mã `#N`, tức thẻ `<sprite=N>`, N từ 0 đến 147 |
| `nhan-ten/` | Nhãn trên đầu nhân vật: khung, thanh, năm shader, gói hiệu ứng quan hàm và tài phú, xem [README](../cong-cu/nhan-ten/README.md) |
| `am/` | 12 âm giao diện, 34 file WAV tổng hợp bằng thuật toán, xem [README](../cong-cu/am/README.md) |
| `chuyen-dong/` | Shader, vết mực, con dấu và thông số chuyển động của nút, kỹ năng, thanh máu, thông báo, xem [README](../cong-cu/chuyen-dong/README.md). |
| `hoat-dong/` | Phúc lợi, chúc phúc, bản đồ, mua bán, hồi sinh, hệ thống |

## Riêng cho style này

- Nhãn tên: hình dáng và chuyển động của quan hàm nằm ở ba chỗ. Shader `asset/nhan-ten/quan-ham.gdshader` (mức gọn khi đông người: `chu-gon.gdshader`), lưới `nguon/nhan-ten/dung_luoi.gd`, số liệu `cau-hinh/quan-ham.json`. Tài phú cũng vậy: `tai-phu.gdshader`, `luoi_tai_phu.gd`, `tai-phu.json`. Khung vẽ bằng lệnh ở `nguon/nhan-ten/dung_khung.py` và `cau-hinh/hinh-ve.json`.
- `chan-dung/` và `ky-nang/` là đĩa tròn đặc, vẽ dưới khung. Đường kính và tâm tính theo khung: `khung_chan_dung` 0,70 chiều rộng, tâm (0,506; 0,492); `khung_muc_tieu` 0,69, tâm (0,498; 0,522); `vong_ky_nang` 0,84, tâm (0,497; 0,508); `vong_dang_chon` 0,71, tâm (0,503; 0,512).
- `hud/vong_phu` là vòng cho nút kỹ năng nhỏ, tâm ở giữa ảnh, lòng vòng 0,83 chiều rộng ảnh. Đĩa kỹ năng đặt 0,87 để không hở mép.
- Hai tấm `hud/nen_man_chinh` và `hud/bieu_tuong_man_chinh` là tấm đã sửa. Tấm Codex vẽ nằm ở `nguon/hud/`; vẽ lại thì chuyển tấm mới vào đó rồi chạy `nguon/hud/dung_tam.py` trước `cat.py`.
- `che-tao/linh_tran`: Codex vẽ trên nền đen, `nguon/che-tao/dung_tam.py` đổi độ sáng thành độ trong. Vẽ lại thì chạy script này trước `cat.py`.
- Màu nền icon kỹ năng cho biết loại chiêu: đỏ là đòn đánh, xanh mực là bị động, vàng là hỗ trợ và vòng sáng. Icon chưa có trong `ky-nang/` thì dùng hình cũ.
- Tấm kỹ năng đã sửa tay: `725-1` thêm mặt trời thứ chín ở giữa, `715-1` thêm ngôi sao thứ bảy. Vẽ lại hai tấm này thì phải đếm lại.

## Biểu cảm chat

- Client ghép tên từ số trong thẻ: `<sprite=36>` là `bieu-cam/bc_36`. Không cần bảng nối. Ảnh vuông, viền kem có sẵn trong hình.
- Trong game cũ, `#51` trùng hình `#49` và `#52` trùng `#50`. Ở đây mỗi mã vẫn có file riêng với hình giống nhau, nên client không phải xử lý ngoại lệ. Hai ô này được chép vào cuối tấm `dau`; vẽ lại 49 hoặc 50 thì chép lại.
- Nhóm có ảnh mẫu và câu tả phong cách riêng ở khóa `ve` trong `cau-hinh/tam/bieu-cam.json`. `nguon/bieu-cam/mau.png` là nhân vật chuẩn, mọi tấm phải theo.

## Font

| Chỗ dùng | Font | Cỡ trên khung 1080 |
|---|---|---|
| Tiêu đề, nút, tab, nhãn chức năng | `ChiTangBong-Title` | từ 28 |
| Nội dung, số liệu | `ChiTangBong-Text` | từ 22 |
| Chat | Font client đang dùng | giữ nguyên |
| Tên nhân vật, NPC, quái, danh hiệu trên đầu | `ChiTangBong-NhanVat` | 31, xem [README nhãn tên](../cong-cu/nhan-ten/README.md) |
| Bang hội, chức vụ, nhãn phụ trên đầu | `ChiTangBong-BangHoi` | 23 |
| Nội dung, mô tả trong thẻ chi tiết vật phẩm, chữ nội dung ở mọi màn | `ChiTangBong-The`, viết tay, nét vừa | 27 đến 38 |
| Tiêu đề mục trong thẻ | `ChiTangBong-TheMuc`, viết tay, đậm | 36 |
| Tên món ở đầu thẻ | `ChiTangBong-TenMon`, bút lông mép hơi xơ | 32 đến 36 |
| Giá trị thuộc tính, tài phú, cường hóa, giá bán | `ChiTangBong-TheDam`, viết tay, hơi đậm, nghiêng | 32 đến 43 |
| Viên nhãn: loại trang bị, khóa, bán, phân giải | `ChiTangBong-Nhan`, cao và hẹp | 30 |

Chữ trên giấy sáng dùng `#23282d`, trên nền mực và nút màu dùng `#f6e7c1`. Chữ đặt thẳng lên cảnh game cần viền tối khoảng 6 px. Chiều cao dòng của Title và Text là 1,46 lần cỡ chữ, của NhanVat và BangHoi là 1,35 đến 1,37 lần.

Bốn font thẻ vẽ bằng image gen theo bốn bảng mẫu của KiemTheMobile#489, mỗi font một bộ nét riêng: `nguon/net-goc-the/` (Content), `net-goc-the-muc/` (Section), `net-goc-the-dam/` (Attribute), `net-goc-ten-mon/` (Item Title). Chữ hoa cao 0,60 lần cỡ, `ascent` 1,17 và `descent` 0,292 giống nhau nên đặt chung một dòng vẫn thẳng chân. Khóa `sau` giữ đuôi chữ g, j, y trong chiều cao dòng. Chữ ơ ư đ lấy nguyên từ tấm `dau` (`"phan": "ca"`) để móc liền nét với thân. Chữ số cùng bề rộng. `chuan.png` trong mỗi thư mục là bảng mẫu của ticket, dùng làm ảnh tham khảo khi vẽ thêm chữ.

`ChiTangBong-Nhan` có bộ nét riêng ở `nguon/net-goc-nhan/`, vẽ bằng image gen từ mô tả bằng lời, không theo font có sẵn. Chữ cao và hẹp, đầu nét đứng cắt xiên nhẹ, dấu nặng vuông, chữ số cùng bề rộng. Cao chữ hoa 0,68, cao dòng bằng ba font thẻ. Các dấu cách nhau và cách thân chữ ít nhất 0,05 lần cỡ, nên ở cỡ 30 dấu chồng không dính.

## Thẻ chi tiết vật phẩm

- Hình `chung/the_*` và `chung/muc_*` gấp 1,5 lần cỡ hiện, trừ `muc_*` là 96 px cho cỡ 36. Hai tấm `the_vat_pham`, `muc_the` do `nguon/the/dung_tam.py` dựng từ `nguon/the/khung.png` và `bieu-tuong.png`; sửa ở đó rồi chạy `cat.py`.
- Thứ tự vẽ: `the_khung`, `the_dau`, `the_vien`. Vẽ `the_vien` sau cùng để nút thắt góc nằm trên nền mực.
- `the_hien_tai` đặt sát góc trái trên của `the_dau`; tâm dải đi qua điểm (55; 55), chữ xoay 45 độ.
- Thỏi bạc dùng `chung/bac`, sao dùng `chung/sao_vang` và `chung/sao_trong`.

## Icon ứng dụng

`asset/icon/xuat/<phương án>/` có đủ file cho Android: `main_192.png`, ba lớp `adaptive_*_432.png` (hình, nền, đơn sắc) và `cua_hang_512.png` cho trang cửa hàng. Hình chính nằm trọn trong vùng tròn 66 dp nên không bị cắt ở mọi kiểu bo góc. Trong Godot, khai báo ở mục Launcher Icons của cấu hình xuất Android.
