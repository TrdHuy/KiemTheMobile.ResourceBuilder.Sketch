# Sketch

Mở PR vào `master` với tiêu đề bắt đầu bằng `[skill125]`. Đặt `front.png`, `side.png` và `back.png` trong cùng thư mục `CharacterActionSet/<giới>/<loại>/<asset>/concept/`. Mỗi ảnh là PNG RGBA tĩnh 1200×1200 và có nền trong suốt.

Sau mỗi lượt QA, CI đăng bảng đo và các overlay trực tiếp trên PR. Mở run **Ruler QA Sketch** để xem hoặc tải artifact `ruler-qa`. PASS xác nhận các phép đo raster tự động đã đạt. Owner duyệt mỹ thuật và các mục UNKNOWN theo quy trình Designer.

## Thiết lập workflow

Đặt Actions secret `KIEMTHE_PROJECT_TOKEN` tại Sketch. Dùng token có quyền ghi vào Project #4, đọc nội dung repo `TrdHuy/KiemTheMobile`, và quyền ghi ở Sketch để đăng comment và đính ảnh. Ruler QA dùng token để checkout commit skill đã ghim và đăng comment sau khi đo. GitHub hiển thị tài khoản sở hữu token trên comment do CI tạo.
Ruler QA dùng sự kiện `pull_request` cho PR từ nhánh trong repo Sketch. PR từ fork được bỏ qua vì bước lấy skill riêng và đính ảnh cần secret của Sketch. PR gắn `[sprite-build]` có thể đi kèm tag concept. Nếu các thay đổi chỉ gồm đầu vào và script dựng sprite hoặc file hạ tầng QA, Ruler QA ghi nhận PR hạ tầng. Nếu có ảnh concept, CI vẫn áp quy tắc của tag concept tương ứng.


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

Đặt `[skill131]` đầu tiêu đề PR và nộp `front.png`, `side.png`, `back.png` cùng `landmarks.json` trong `CharacterActionSet/Male/<Armor|Helm|Hair>/<asset>/concept/`. Skill 131 dùng AI Vision đọc cả ba ảnh để xuất mốc vào JSON. CI xác nhận SHA-256 và kích thước từng PNG rồi đọc các mốc tại SHA của PR, dùng bản skill và baseline đã ghim, rồi đính ba ruler overlay và bảng đo lên PR.

Bảng ghi kích thước nhân vật, tỉ lệ cơ thể, đối xứng trái/phải ở Front và Back, cùng tỉ lệ khuôn mặt nhìn được ở Front và Side. Đơn vị là px trên lưới 1200 hoặc tỉ số. Mốc xanh thuộc baseline, dấu cộng cam là tọa độ đã nộp. Một số mốc bị che ngay trên baseline nên bảng ghi rõ giới hạn tham chiếu.

FAIL khi có sai lệch vượt ngưỡng. CI yêu cầu đủ 46 tọa độ và dùng tất cả tọa độ để tính. Thiếu tọa độ làm CI báo BLOCKED. PASS khi tất cả phép so có tham chiếu và áp dụng được đều đạt. Trang phục, độ rộng quần và phụ kiện có thể thay đổi. Layer và plan là dữ liệu tùy chọn cho bước xử lý trang bị.

## Build sprite Armor00

Thêm `[sprite-build]` vào tiêu đề PR để dựng FreeNormalStand từ GLB và ba JSON. CI chạy khi thêm tag hoặc push commit lên PR đã có tag. Có thể dùng cùng `[skill131]` khi nộp cả ảnh concept. Workflow dùng Blender 5.3.0 và Designer Skill đã ghim trong `model.json`.

Mở comment **[SPRITE-BUILD]** để xem GIF tám hướng, sheet tổng và bảy sheet bộ phận của commit đã build. Tải ZIP trong comment để lấy manifest và script Unity Editor. Mỗi ô là 320 × 240 px, mười frame một hướng, 10 FPS. Để đóng bundle, giải nén ZIP, chép `unity/Editor/BuildCharacterBundles.cs` vào `Assets/Editor/` của project Unity, rồi gọi `-executeMethod BuildCharacterBundles.Build -spritePackage <thư-mục-giải-nén> -bundleOut <thư-mục-bundle>` với build target cần dùng.

### QA silhouette trong sprite build

CI dùng sprite tổng trong ZIP vừa build và sprite Legacy ghép đúng pivot/XML. Với Armor00 nam dùng `MeleeWCut`, cần đủ 104 ô ở 25 FPS. Mỗi ô cần coverage ≥ 75% và IoU ≥ 55%. Thiếu dữ liệu hoặc còn ô dưới ngưỡng chưa duyệt sẽ làm job `armor00` báo lỗi. Comment **[SPRITE-BUILD]** hiển thị overlay của các ô cần soi. Artifact chứa ZIP sprite, ảnh overlay từng ô, số đo trong `silhouette/qa.json` và kết quả duyệt trong `silhouette-gate.json`. Action chưa hiệu chuẩn được ghi riêng là đã đo hoặc thiếu nguồn đối chiếu.

Nếu cần sửa pose, push bản sửa để CI đo lại. Nếu chấp nhận sai khác thị giác, người có quyền ghi gửi review **Approve** trên chính commit đã đo. Dùng mỗi dòng cho một nhóm ô cùng lý do theo cú pháp dưới đây, thay tên action, danh sách ô và lý do bằng kết quả đã xem.

```text
[silhouette-ok] MeleeWCut E/6 NE/6 | <lý do>
```

Sau khi duyệt, chọn **Re-run failed jobs** trong lượt Actions của commit đó. Review mới nhất của mỗi người trên commit thay cho quyết định trước của người đó. CI đối chiếu từng ô được ghi trong review. Thiếu frame hoặc lỗi đo vẫn phải sửa dữ liệu và chạy lại.
