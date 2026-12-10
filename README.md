# Sketch

Mở PR vào `master` với tiêu đề bắt đầu bằng `[skill125]`. Đặt `front.png`, `side.png` và `back.png` trong cùng thư mục `CharacterActionSet/<giới>/<loại>/<asset>/concept/`. Mỗi ảnh là PNG RGBA tĩnh 1200×1200 và có nền trong suốt.

Sau mỗi lượt QA, CI đăng bảng đo và các overlay trực tiếp trên PR. Mở run **Ruler QA Sketch** để xem hoặc tải artifact `ruler-qa`. PASS xác nhận các phép đo raster tự động đã đạt. Owner duyệt mỹ thuật và các mục UNKNOWN theo quy trình Designer.

## Thiết lập workflow

Đặt Actions secret `KIEMTHE_PROJECT_TOKEN` tại Sketch. Dùng token có quyền ghi vào Project #4, đọc nội dung repo `TrdHuy/KiemTheMobile`, và quyền ghi ở Sketch để đăng comment và đính ảnh. Ruler QA dùng token để checkout commit skill đã chốt cho lượt QA và đăng comment sau khi đo. GitHub hiển thị tài khoản sở hữu token trên comment do CI tạo.
Ruler QA dùng sự kiện `pull_request` cho PR từ nhánh trong repo Sketch. PR từ fork được bỏ qua vì bước lấy skill riêng và đính ảnh cần secret của Sketch. PR gắn `[sprite-build]` có thể đi kèm tag concept. Nếu các thay đổi chỉ gồm đầu vào và script dựng sprite hoặc file hạ tầng QA, Ruler QA ghi nhận PR hạ tầng. Nếu có ảnh concept, CI vẫn áp quy tắc của tag concept tương ứng.


Với PR `[skill125]` và `[skill131]`, đầu mỗi lượt CI đọc HEAD của nhánh mặc định ở `TrdHuy/KiemTheMobile` một lần. Checkout, đo ảnh và kiểm thử dùng đúng SHA đó. Comment QA ghi SHA đầy đủ để có thể checkout lại và tái lập kết quả. Khi skill mới được merge, lượt QA kế tiếp tự dùng revision mới. Sau khi workflow có mặt trên `master`, chạy PR concept thử và đối chiếu kết quả trên SHA PR. Khi Owner duyệt revision và kiểm chứng xong, chọn commit status **Ruler QA** trong quy tắc merge `master`.

## Baseline nhân vật nam

PR có tiêu đề bắt đầu bằng `[baseline]` vào `master`. Chỉ thêm/sửa file ở:

```text
CharacterActionSet/Male/Baseline/
├── front.png
└── manifest.json
```

`side.png` và `back.png` có thể bổ sung sau cùng manifest. Giữ nguyên byte ảnh Owner cung cấp, không resize, chuẩn hóa hay tự generate góc còn thiếu. Từ v3, ảnh nguồn có thể là PNG RGB nền liền hoặc PNG RGBA có nền trong suốt. Baseline v1 và v2 dùng RGBA có nền trong suốt. Mỗi PNG phải là ảnh tĩnh, tối đa 4096 px mỗi chiều và 7.200.000 byte.

Manifest: schema `kiemthe.sketch.baseline.v1`, character `Male`, version (số nguyên dương), status `source-reference`, source (nguồn thực tế), files (map tên file PNG đến format, mode, width, height, bytes, sha256, git_blob_sha1). Phải khai đủ ảnh thực có trong thư mục.

CI `[baseline]` chỉ kiểm integrity từ blob đúng SHA PR, không áp QA concept 1200×1200, không yêu cầu 3 view khi mới có Front. PASS không xác nhận tỷ lệ, pose hoặc baseline đã được duyệt để dùng làm ruler. Không sửa ảnh nguồn nhằm đạt QA.

PR `[skill125]` và CI concept hiện tại không đổi.

## Character Concept Edit

Đặt `[skill131]` đầu tiêu đề PR và nộp `front.png`, `side.png`, `back.png` cùng `landmarks.json` trong `CharacterActionSet/Male/<Armor|Helm|Hair>/<asset>/concept/`. Skill 131 dùng AI Vision đọc cả ba ảnh để xuất mốc vào JSON. CI xác nhận SHA-256 và kích thước từng PNG rồi đọc các mốc tại SHA của PR, dùng commit skill của lượt QA và revision baseline do skill ghim, rồi đính ba ruler overlay và bảng đo lên PR.

Bảng ghi kích thước nhân vật, tỉ lệ cơ thể, đối xứng trái/phải ở Front và Back, cùng tỉ lệ khuôn mặt nhìn được ở Front và Side. Đơn vị là px trên lưới 1200 hoặc tỉ số. Mốc xanh thuộc baseline, dấu cộng cam là tọa độ đã nộp. Một số mốc bị che ngay trên baseline nên bảng ghi rõ giới hạn tham chiếu.

FAIL khi có sai lệch vượt ngưỡng. CI yêu cầu đủ 46 tọa độ và dùng tất cả tọa độ để tính. Thiếu tọa độ làm CI báo BLOCKED. PASS khi tất cả phép so có tham chiếu và áp dụng được đều đạt. Trang phục, độ rộng quần và phụ kiện có thể thay đổi. Layer và plan là dữ liệu tùy chọn cho bước xử lý trang bị.

## Build sprite Armor00

Thêm `[sprite-build]` vào tiêu đề PR để dựng sprite từ GLB gốc và recipe YAML của action. CI chạy khi thêm tag hoặc push commit lên PR đã có tag. Có thể dùng cùng `[skill131]` khi nộp cả ảnh concept. Workflow dùng Blender 5.3.0 và Designer Skill đã ghim trong `model.yml`.

Mở comment **[SPRITE-BUILD]** để xem GIF tám hướng, sheet tổng và bảy sheet bộ phận của commit đã build. Tải ZIP trong comment để lấy manifest và script Unity Editor. Mỗi ô là 320 × 240 px, mười frame một hướng, 10 FPS. Để đóng bundle, giải nén ZIP, chép `unity/Editor/BuildCharacterBundles.cs` vào `Assets/Editor/` của project Unity, rồi gọi `-executeMethod BuildCharacterBundles.Build -spritePackage <thư-mục-giải-nén> -bundleOut <thư-mục-bundle>` với build target cần dùng.

### Rebuild từ recipe của vòng review

Với Armor00, `model.yml` ghim GLB raw trong release, SHA của GLB đã skin và commit công cụ của repo tổng. `rig.yml` tái tạo đúng byte GLB đã skin. Mỗi Action có `actions/<Action>.action.yml` và profile A3 `actions/<Action>.render.json`. Mapping mặt trong `parts.json` và nhóm bundle Unity trong `bundle-groups.json` dùng chung cho các Action. Hai slot `WEPLEFT` và `WEPRIGHT` chứa bàn tay trái và phải của bộ tay không.

Trên PR có tag `[sprite-build]`, sửa Action hoặc profile riêng sẽ build Action đó. Sửa rig, model hoặc mapping sẽ build lại các Action dùng chung. Job **Armor00 · yaml** tải GLB theo tên file và tag trong YAML, kiểm SHA, tái dựng blend, render đầy đủ các pose ở tám hướng và đóng ZIP Unity. Manifest ZIP ghi SHA đầu vào, preset A3, pivot theo scene, thứ tự lớp từng ô và số đo so ảnh ghép với ảnh nguyên khối. Artifact trên Actions có tên `armor00-sprites-yaml`. Khi sửa script build dùng chung, đổi nhóm bundle hoặc chạy workflow thủ công trên `master`, CI dựng tất cả action của Armor00. Workflow chỉ nhận PR nội bộ vào `master`. Script Sketch, công cụ Designer và nguồn GLB dùng các revision đã ghim. Khi cập nhật script, chốt commit script trước rồi cập nhật `SKETCH_TOOLS_SHA` trong workflow.

Để chạy build YAML trên Linux với Blender 5.3.0 và Bubblewrap, checkout repo tổng tại `rebuild.tools_commit` vào thư mục `pinned-designer`. Dùng Python 3.12 trong một virtualenv và thư mục output mới. Khi đã có GLB gốc, thêm `--glb <đường-dẫn>` để dùng bản cục bộ và đối chiếu cùng SHA.

```bash
python -m pip install 'Pillow==12.2.0' 'ruamel.yaml==0.19.1' 'numpy==2.5.5' 'scipy==1.18.1'
python .github/scripts/character_sprites/build.py \
  --model CharacterActionSet/Male/Armor/armor00/model.yml \
  --action FreeNormalStand --designer pinned-designer --out build-yaml/FreeNormalStand
```

### Dựng lại bản BANG lịch sử

Để dùng script BANG cùng GLB, metadata và phiên bản Designer tương ứng, checkout Sketch tại commit [51ba412](https://github.com/TrdHuy/KiemTheMobile.ResourceBuilder.Sketch/tree/51ba4121a6aa696b3b170c3afe60e1e465c04e85). Ở commit đó, workflow `build-character-sprites.yml` ghi lệnh build và `CharacterActionSet/Male/Armor/armor00/model.json` ghi tên GLB trên release, SHA và đường dẫn clip.
