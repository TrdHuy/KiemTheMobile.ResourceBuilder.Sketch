# Sketch

Mở PR vào `master` với tiêu đề bắt đầu bằng `[skill125]`. Đặt `front.png`, `side.png` và `back.png` trong cùng thư mục `CharacterActionSet/<giới>/<loại>/<asset>/concept/`. Mỗi ảnh là PNG RGBA tĩnh 1200×1200 và có nền trong suốt.

Mở run **Ruler QA Sketch** trong Actions để xem bảng đo và tải artifact `ruler-qa`. PASS xác nhận các phép đo raster tự động đã đạt. Owner duyệt mỹ thuật và các mục UNKNOWN theo quy trình Designer.

## Thiết lập workflow

Đặt Actions secret `KIEMTHE_PROJECT_TOKEN` tại Sketch. Dùng token có quyền ghi vào Project #4 và quyền đọc nội dung repo `TrdHuy/KiemTheMobile`. Workflow Ruler QA dùng token ở bước checkout commit skill đã ghim.

`SKILL125_SHA` trong workflow trỏ tới commit Character Concept được duyệt. Sau khi workflow có mặt trên `master`, chạy PR concept thử và đối chiếu kết quả trên SHA PR. Khi Owner duyệt revision và kiểm chứng xong, chọn commit status **Ruler QA** trong quy tắc merge `master`.
