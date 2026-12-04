# Sketch

Mở PR vào `master` với tiêu đề bắt đầu bằng `[skill125]`. Đặt `front.png`, `side.png` và `back.png` trong cùng thư mục `CharacterActionSet/<giới>/<loại>/<asset>/concept/`. Mỗi ảnh là PNG RGBA tĩnh 1200×1200 và có nền trong suốt.

Sau mỗi lượt QA, CI đăng bảng đo và các overlay trực tiếp trên PR. Mở run **Ruler QA Sketch** để xem hoặc tải artifact `ruler-qa`. PASS xác nhận các phép đo raster tự động đã đạt. Owner duyệt mỹ thuật và các mục UNKNOWN theo quy trình Designer.

## Thiết lập workflow

Đặt Actions secret `KIEMTHE_PROJECT_TOKEN` tại Sketch. Dùng token có quyền ghi vào Project #4, đọc nội dung repo `TrdHuy/KiemTheMobile`, và quyền ghi ở Sketch để đăng comment và đính ảnh. Ruler QA dùng token để checkout commit skill đã ghim và đăng comment sau khi đo. GitHub hiển thị tài khoản sở hữu token trên comment do CI tạo.

`SKILL125_SHA` trong workflow trỏ tới commit Character Concept được duyệt. Sau khi workflow có mặt trên `master`, chạy PR concept thử và đối chiếu kết quả trên SHA PR. Khi Owner duyệt revision và kiểm chứng xong, chọn commit status **Ruler QA** trong quy tắc merge `master`.

## Baseline nhân vật nam

PR có tiêu đề bắt đầu bằng `[baseline]` vào `master`. Chỉ thêm/sửa file ở:

```text
CharacterActionSet/Male/Baseline/
├── front.png
└── manifest.json
```

`side.png` và `back.png` có thể bổ sung sau cùng manifest. Giữ nguyên byte ảnh Owner cung cấp, không resize, chuẩn hóa hay tự generate góc còn thiếu. Mỗi ảnh là PNG RGBA tĩnh, có nền trong suốt; giới hạn đọc an toàn mỗi chiều 4096 px và 7.200.000 byte, không phải chuẩn ruler.

Manifest: schema `kiemthe.sketch.baseline.v1`, character `Male`, version (số nguyên dương), status `source-reference`, source (nguồn thực tế), files (map tên file PNG đến format, mode, width, height, bytes, sha256, git_blob_sha1). Phải khai đủ ảnh thực có trong thư mục.

CI `[baseline]` chỉ kiểm integrity từ blob đúng SHA PR, không áp QA concept 1200×1200, không yêu cầu 3 view khi mới có Front. PASS không xác nhận tỷ lệ, pose hoặc baseline đã được duyệt để dùng làm ruler. Không sửa ảnh nguồn nhằm đạt QA.

PR `[skill125]` và CI concept hiện tại không đổi.

## Character Concept Edit

Đặt tag `[skill131]` đầu tiêu đề PR. Mỗi PR bàn giao một bộ trong `CharacterActionSet/Male/<Armor|Helm|Hair>/<asset>/concept/`. Ba PNG front/side/back là ảnh raw hoặc ảnh ghép đầu vào trên lưới đã căn. Kèm `<view>-layer.png` cùng `<view>-plan.json` khi có dữ liệu layer và correction. CI lấy baseline nam từ revision đã ghim, đọc blob ảnh ở đúng SHA của PR và chạy lại CLI offline. Xem bảng sáu nhóm QA và overlay trên comment của lượt chạy. BLOCKED có nghĩa còn thiếu dữ liệu để kết luận toàn bộ sáu nhóm.
