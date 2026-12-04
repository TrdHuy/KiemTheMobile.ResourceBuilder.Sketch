# Sketch

Mở PR vào `master` với tiêu đề bắt đầu bằng `[skill125]`. Đặt `front.png`, `side.png` và `back.png` trong cùng thư mục `CharacterActionSet/<giới>/<loại>/<asset>/concept/`. Mỗi ảnh là PNG RGBA tĩnh 1200×1200 và có nền trong suốt.

Mở run **Ruler QA Sketch** trong Actions để xem bảng đo và tải artifact `ruler-qa`. PASS xác nhận các phép đo raster tự động đã đạt. Owner duyệt mỹ thuật và các mục UNKNOWN theo quy trình Designer.

## Thiết lập workflow

Cài GitHub App đọc skill vào repo `TrdHuy/KiemTheMobile` với quyền repository `Contents: read`. Trong Sketch, cấu hình Actions variable `RULER_QA_APP_ID` và secret `RULER_QA_APP_PRIVATE_KEY`. Workflow yêu cầu installation token giới hạn ở repo skill với cùng quyền đọc. Giữ khóa riêng trong Actions Secrets.

`SKILL125_SHA` trong workflow trỏ tới commit Character Concept được duyệt. Sau khi workflow có mặt trên `master`, chạy PR concept thử và đối chiếu kết quả trên SHA PR. Khi Owner duyệt revision và kiểm chứng xong, chọn commit status **Ruler QA** trong quy tắc merge `master`.
