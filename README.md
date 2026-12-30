# Sketch

Mở PR vào `master` với tiêu đề bắt đầu bằng `[skill125]`. Đặt `front.png`, `side.png` và `back.png` trong cùng thư mục `CharacterActionSet/<giới>/<loại>/<asset>/concept/`. Mỗi ảnh là PNG RGBA tĩnh 1200×1200 và có nền trong suốt.

Sau mỗi lượt QA, CI đăng bảng đo và các overlay trực tiếp trên PR. Mở run **Ruler QA Sketch** để xem hoặc tải artifact `ruler-qa`. PASS xác nhận các phép đo raster tự động đã đạt. Owner duyệt mỹ thuật và các mục UNKNOWN theo quy trình Designer.

## Thiết lập workflow

Đặt Actions secret `KIEMTHE_PROJECT_TOKEN` tại Sketch. Dùng token có quyền ghi vào Project #4, đọc nội dung repo `TrdHuy/KiemTheMobile`, và quyền ghi ở Sketch để đăng comment và đính ảnh. Ruler QA dùng token để checkout commit skill đã chốt cho lượt QA và đăng comment sau khi đo. GitHub hiển thị tài khoản sở hữu token trên comment do CI tạo.
Ruler QA dùng sự kiện `pull_request` cho PR từ nhánh trong repo Sketch. PR từ fork được bỏ qua vì bước lấy skill riêng và đính ảnh cần secret của Sketch. PR gắn `[sprite-build]` có thể đi kèm tag concept. Nếu các thay đổi chỉ gồm đầu vào và script dựng sprite hoặc file hạ tầng QA, Ruler QA ghi nhận PR hạ tầng. Nếu có ảnh concept, CI vẫn áp quy tắc của tag concept tương ứng.


Với PR `[skill125]` và `[skill131]`, đầu mỗi lượt CI đọc HEAD của nhánh mặc định ở `TrdHuy/KiemTheMobile` một lần. Checkout, đo ảnh và kiểm thử dùng đúng SHA đó. Comment QA ghi SHA đầy đủ để có thể checkout lại và tái lập kết quả. Khi skill mới được merge, lượt QA kế tiếp tự dùng revision mới. Sau khi workflow có mặt trên `master`, chạy PR concept thử và đối chiếu kết quả trên SHA PR. Khi Owner duyệt revision và kiểm chứng xong, chọn commit status **Ruler QA** trong quy tắc merge `master`.

## Bộ UI trong game

Đặt `[ui]` đầu tiêu đề PR và chỉ sửa file trong `UI/`. Workflow **UI QA** kiểm đủ món, nền trong suốt, lề 9-slice, bảng màn và font. Ruler QA ghi nhận PR này là hạ tầng vì không có ảnh concept nhân vật. Mỗi style là một thư mục trong `UI/` chỉ có hình và cấu hình, code dùng chung ở `UI/cong-cu/`. Cách dùng và cách thêm style mới ở [UI/README.md](UI/README.md).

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

Trên PR có tag `[sprite-build]`, sửa Action hoặc profile riêng sẽ build Action đó. Sửa rig, model hoặc mapping sẽ build lại các Action dùng chung. Mỗi job **Armor00 · <action>** tải GLB theo tên file và tag trong YAML, kiểm SHA, tái dựng blend, render đầy đủ các pose ở tám hướng và đóng ZIP Unity. Manifest ZIP ghi SHA đầu vào, preset A3, pivot theo scene, thứ tự lớp từng ô và số đo so ảnh ghép với ảnh nguyên khối. Artifact trên Actions có tên `armor00-sprites-yaml-<action>` (hoặc `armor00-sprites-yaml-batch-<n>` nếu vượt 256 action). Mỗi action vẫn có ZIP độc lập. Khi chỉ build một action, comment giữ đủ GIF và tám sheet; khi build hàng loạt, comment giữ GIF đối chiếu từng action, còn sheet nằm trong ZIP để tránh giới hạn comment/attachment. Khi sửa script build dùng chung, đổi nhóm bundle hoặc chạy workflow thủ công trên `master`, CI dựng tất cả action của Armor00. Workflow chỉ nhận PR nội bộ vào `master`. Script Sketch, công cụ Designer và nguồn GLB dùng các revision đã ghim. Khi cập nhật script, chốt commit script trước rồi cập nhật `SKETCH_TOOLS_SHA` trong workflow. `DESIGNER_TOOLS_SHA` phải trùng `rebuild.tools_commit` trong model.yml.

### Dynamic CI và benchmark

- Select tạo matrix JSON: một job mỗi action đến giới hạn 256 job, không đặt `max-parallel`, `fail-fast: false`. Trên 256, chia tự động thành batch tối đa bốn action mỗi runner (giới hạn 360 phút/job), giữ ZIP riêng từng action; trên 1024, dừng và yêu cầu chia workflow run, không bỏ action âm thầm.
- Mỗi job chuẩn bị blend một lần. Blender worker chia tám hướng vào thư mục riêng, dùng cùng manifest/prepared.blend chỉ đọc, ghép lại rồi chạy QA đầy đủ. Auto lấy CPU affinity/quota và RAM khả dụng; ngân sách ban đầu 3 GiB/worker + 1 GiB dự phòng, mục tiêu khoảng hai thread/worker; không phải kết quả benchmark. Có thể dùng `--render-workers 1|2|4` để đo; yêu cầu vượt ngân sách bị từ chối. Không đổi samples, keyframe, pivot hay schema ZIP. `render/parallel.json` lưu allocation và thời gian.
- Sau matrix, aggregate tải ZIP của các job thành công, kiểm đủ action dự kiến, index Legacy một lần và đăng comment duy nhất. Job bị lỗi không hủy các job còn lại; artifact đã upload giữ nguyên. Chạy lại failed jobs dùng lại artifact cùng workflow run (overwrite artifact của job chạy lại).
- PR hạ tầng nội bộ có tag `[sprite-ci]` chạy benchmark JumpFly với 1, 2, 4 worker, không render lại toàn bộ catalog. Bảng thời gian và so sánh pixel xuất hiện trong **Armor00 · benchmark report** và comment tổng hợp trên PR. Comment dùng cố định artifact `bench-2` để dựng GIF Legacy–A3 và tám sheet, ghi rõ mẫu 2 worker; cả ba artifact vẫn được giữ riêng. Aggregate chờ benchmark rồi đăng/cập nhật một comment, kể cả khi benchmark lỗi; không gộp ba ZIP trùng đường dẫn. Trên master, dùng workflow_dispatch với `action` và `benchmark=true` để đo action khác; `render_workers` phải để auto. Nếu tài nguyên không đủ cho cấu hình thử, job báo lỗi ngân sách. Benchmark một lượt không đủ để kết luận cấu hình tối ưu; pixel khác baseline được ghi cảnh báo rõ, không tự hạ chất lượng hoặc thay policy từ một mẫu.

Để chạy build YAML trên Linux với Blender 5.3.0 và Bubblewrap, checkout repo tổng tại `rebuild.tools_commit` vào thư mục `pinned-designer`. Dùng Python 3.12 trong một virtualenv và thư mục output mới. Khi đã có GLB gốc, thêm `--glb <đường-dẫn>` để dùng bản cục bộ và đối chiếu cùng SHA.

```bash
python -m pip install 'Pillow==12.2.0' 'ruamel.yaml==0.19.1' 'numpy==2.5.5' 'scipy==1.18.1'
python .github/scripts/character_sprites/build.py \
  --model CharacterActionSet/Male/Armor/armor00/model.yml \
  --action FreeNormalStand --designer pinned-designer --out build-yaml/FreeNormalStand
```

### Đưa sprite sang client Godot

Workflow **Đưa sprite sang Godot** (`export-godot.yml`) tạo PR vào nhánh `godot` của `TrdHuy/KiemTheMobile.Client.Resources_001`.

| Cách chạy | Action được đưa sang |
|---|---|
| Merge PR `[sprite-build]` vào `master` | Các action có YAML đổi trong PR. Đổi rig, model hoặc mapping thì đưa tất cả |
| **Run workflow** trên `master` | Theo đường dẫn ở ô `path`, xem bảng dưới |

| Ô `path` | Kết quả |
|---|---|
| `CharacterActionSet/Male/Armor/armor00` | Tất cả action của bộ và của các bộ trỏ về nó |
| `CharacterActionSet/Male/Helm/helm00` | Tất cả action, chỉ đầu và tóc |
| `CharacterActionSet/Male/Weapon/kongshou` | Các action tay không và cưỡi ngựa, chỉ bàn tay |
| `CharacterActionSet/Male/Armor/armor00/actions/DartThrow` (có hoặc không có `.action.yml`) | Chỉ `DartThrow` |
| `CharacterActionSet/Male/Armor/armor00/actions/Ride*` | Cả nhóm `Ride*` |

Nhiều đường dẫn của cùng một bộ cách nhau bằng dấu phẩy.

- Workflow dùng lại ZIP mới nhất có SHA của mọi YAML đầu vào trùng với `master`. Action chưa có ZIP khớp hoặc ZIP đã hết hạn được render bằng chính matrix của **Build sprite nhân vật**: mỗi action một runner, tám hướng chia cho các Blender worker. Chọn `rebuild` khi cần render lại dù đã có ZIP, ví dụ sau khi sửa script render.
- Chỉ các layer thuộc thư mục có `model.yml` hoặc `asset.yml` được đưa sang. Hiện là `BODY`, `LEFTHAND`, `RIGHTHAND` của `Armor/armor00`, `HEAD`, `HAIR` của `Helm/helm00` và `WEPLEFT`, `WEPRIGHT` của bốn bộ tay không `kongshou`, `anqi`, `chanshou`, `null`.
- Thư mục `Weapon` chỉ nhận những action đã có ở nhánh đích. Tay không không có `MeleeW*`, `RangeW*`, `DoubleW*` vì client dùng sprite của vũ khí cho các action đó.
- PR kèm GIF so bản đang dùng với layer mới ghép cùng phần còn lại của nhân vật trong game, và liệt kê action bị rời bàn tay. Cảnh báo này không chặn việc tạo PR.
- Nếu PR trước còn mở, workflow thêm commit vào PR đó. Không có gì đổi thì không tạo PR.
- `KIEMTHE_PROJECT_TOKEN` cần thêm quyền Contents và Pull requests (đọc và ghi) ở `Client.Resources_001`.

### Đưa UI sang client Godot

Workflow **Đưa UI sang Godot** (`export-ui-godot.yml`) tạo một PR vào nhánh `godot` của `Client.Resources_001`, gồm `ui/<nhóm>.zip`, `ui/font.zip` và `index/ui.json`.

| Cách chạy | Kết quả |
|---|---|
| Merge PR có đổi hình hoặc cấu hình `UI/ThuyMac/`, `UI/quy-uoc/`, `UI/cong-cu/` vào `master` | PR lấy hình từ `master` mới nhất, sẵn sàng duyệt |
| **Run workflow** trên `master` | Như trên |
| PR đang mở có đổi các thư mục trên và có `[ui-godot]` trong tiêu đề | PR nháp lấy hình từ PR đó. Nếu PR từ `master` đang chờ duyệt thì không ghi đè |

- Nhóm là thư mục trong `asset/` có `mon/` và `ui.json`. Thêm nhóm mới không phải sửa workflow.
- Món có alpha nén WebP không mất dữ liệu, ảnh nền không alpha nén chất lượng 95.
- Hình giải nén từ gói phải qua `kiem.py` và `kiem_font.py` thì mới tạo PR.
- Đổi một hình chỉ đổi gói của nhóm đó. Không có gì đổi thì không có commit mới.

### Hiệu ứng kỹ năng

Hình hiệu ứng dựng từ shader và file thông số trong `Effect/`. Contract: [Effect/README.md](Effect/README.md). Dựng ở máy: [Effect/cong-cu/README.md](Effect/cong-cu/README.md).

### Đưa map sang client Godot

Workflow **Đưa map sang Godot** (`export-map-godot.yml`) tạo một PR vào nhánh `godot` của `Client.Resources_001` cho mọi thư mục trong `Terrain/` có `map.json` khai `map_id` và `goi`.

| Cách chạy | Kết quả |
|---|---|
| Merge PR có đổi `Terrain/` vào `master` | PR lấy map từ `master` mới nhất, sẵn sàng duyệt |
| **Run workflow** trên `master` | Như trên |
| PR đang mở có đổi `Terrain/` và có `[map-godot]` trong tiêu đề | PR nháp lấy map từ PR đó. Nếu PR từ `master` đang chờ duyệt thì không ghi đè |

- Mỗi map ra `map/<goi>/images.zip`, `layers.zip`, `grid-<id>.zip`, `preview.zip` và một mục trong `index/terrain.json`.
- Workflow không đổi `index/map/<id>.json`, nên map trong game chỉ đổi khi client và server cùng chuyển.
- NPC hoặc cổng đứng ở ô không đi được, lưới sai cỡ, thiếu hình cây thì dừng, không tạo PR.
- Cách bày file trong một map: [Terrain/LangBenTruc/README.md](Terrain/LangBenTruc/README.md).

### Dùng lại model cho bộ khác

Bộ dùng chung model và action với bộ khác chỉ cần một file `asset.yml`, không chép `model.yml`, `rig.yml` hay `actions/`:

```yaml
# CharacterActionSet/Male/Helm/helm00/asset.yml
source: CharacterActionSet/Male/Armor/armor00
```

- Bộ nhận các layer của nhóm mang đường dẫn của nó trong `bundle-groups.json` của bộ nguồn.
- Bộ không có nhóm riêng thì ghi thêm `layers`, trùng với layer của một nhóm. Ví dụ `Weapon/anqi` dùng chung bàn tay với `kongshou`: `layers: WEPLEFT WEPRIGHT`. Cách này không đổi `bundle-groups.json` nên ZIP đã render vẫn dùng lại được.
- Không render thêm: sprite lấy từ ZIP của bộ nguồn.
- Action của bộ nguồn đổi thì workflow đưa sang Godot cập nhật mọi bộ trỏ về nó trong cùng một PR.

### Dựng lại bản BANG lịch sử

Để dùng script BANG cùng GLB, metadata và phiên bản Designer tương ứng, checkout Sketch tại commit [51ba412](https://github.com/TrdHuy/KiemTheMobile.ResourceBuilder.Sketch/tree/51ba4121a6aa696b3b170c3afe60e1e465c04e85). Ở commit đó, workflow `build-character-sprites.yml` ghi lệnh build và `CharacterActionSet/Male/Armor/armor00/model.json` ghi tên GLB trên release, SHA và đường dẫn clip.

## Giấy phép

Giữ toàn bộ bản quyền. Repo công khai chỉ để xem, không ai được sử dụng, sao chép, sửa hay phân phối nếu chưa có văn bản cho phép. Xem [LICENSE](LICENSE).
