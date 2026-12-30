# Xếp atlas và nén ASTC cho gói nhân vật Godot

Bộ công cụ đổi hình nhân vật thành gói cho client Godot (`TrdHuy/ktmcli`). Mỗi gói có hai bản: PNG giống nguồn từng điểm
ảnh, và ASTC 4x4 để GPU đọc thẳng. Asset mới và gói cũ dùng chung bộ này.

## Chạy

```sh
pip install 'Pillow==12.2.0' 'numpy==2.4.6'
export ASTCENC=$(python tools/godot_atlas/texture_compress.py install <thư mục>)
python tools/godot_atlas/convert_assets.py <ZIP | thư mục | @danh-sách.txt> --out <thư mục>
```

| Tùy chọn | Dùng khi |
|---|---|
| `--dry-run` | Chỉ đọc và kiểm nguồn, không ghi gì |
| `--only '*/armor00/DartThrow_*'` | Chọn một phần của thư mục nguồn |
| `--profile png` | Chỉ tạo một bản |
| `--align source` | Chuyển gói lấy từ bundle Unity. Hình được đặt lại đúng lưới ETC2 cũ nên mất ít hơn khi nén lần nữa |
| `--jobs 4` | Số tiến trình |

Kết quả nằm ở `<out>/png`, `<out>/astc4x4`, `<out>/receipts` và `<out>/manifest.json`. Có gói lỗi thì mã thoát là 1 và
manifest ghi `complete: false`. Chạy lại thì chỉ dựng phần có nguồn, cấu hình hoặc công cụ đã đổi.

Code khác gọi `convert_assets.build(danh sách Sprite, profile, cấu hình, astcenc)` để đi thẳng từ hình vừa render.

## Định dạng, version 1

| Bản | Đường dẫn trên nhánh `godot` | Trong ZIP | Chỉ mục |
|---|---|---|---|
| `png` | `character/<nhóm>/<action>_<hướng>.zip` | `clip.png`, `parts.json`, `texture.json` | `index/layers-<action>.json` |
| `astc4x4` | `astc4x4/character/<nhóm>/<action>_<hướng>.zip` | `clip.astc`, `parts.json`, `texture.json` | `index/layers-<action>.astc4x4.json` |

- `parts.json`: mỗi hàng là `[frame, part, x, y, rộng, cao, dx, dy]`, giống nhau ở hai bản.
- `clip.astc`: file `.astc` chuẩn, header 16 byte, block 4x4, một mức mip, cạnh chia hết cho 4 và tối đa 2048.
- `texture.json`: `version`, `profile`, `width`, `height`, `mipmaps`, `pixels`. `pixels` là mã băm của atlas trước khi nén,
  hai bản của cùng một gói phải trùng nhau.
- Gói không có `texture.json` là định dạng cũ, công cụ và client vẫn đọc.

Công cụ dừng khi gói sai header, sai kích thước, thiếu hàng, hình bị trống sau khi nén, hoặc gói đích có version mới hơn.
Độ lệch màu của ASTC (`psnr`, `alpha_iou`) chỉ là số báo cáo trong manifest.

## Asset mới từ Sketch

`export-godot.yml` gọi thẳng `build()` với hình vừa render, ghi cả hai bản và hai chỉ mục rồi mở PR vào nhánh `godot` của
`Client.Resources_001`. Gói không đổi hình thì giữ nguyên byte. Script dừng nếu gói đích có version mới hơn.

## Bộ áo mặc định

`base/actors.zip` là tấm ghép sẵn từ `armor00`, `helm00`, `kongshou` và `danshoujian01` của 8 action. PR nào đổi các gói đó thì
script ghép lại file này trong cùng PR, cho cả hai workflow. Khi nhánh đích có `index/base.astc4x4.json`, bản
`astc4x4/base/actors.zip` cũng được làm lại cùng lúc bằng `godot_base.py`. Cách ghép là lệnh `content_tree.py outfit` của ktmcli, ghim
theo `COMMIT` trong `.github/scripts/character_sprites/godot_outfit.py`. ktmcli đổi cách ghép hoặc đổi danh sách action thì
đổi commit ghim.

## Chuyển gói đang có

Chạy tay `migrate-godot.yml`. Nguồn là chính gói trên nhánh `godot`, không cần Blender. Mọi phạm vi, kể cả `*`, đi vào **một PR**.

| Ô nhập | Ví dụ |
|---|---|
| `group` | `Male/Armor`, `Rider`, `Male/* Female/*`, `*` |
| `sets` | `armor00 armor1*`, `*` |
| `actions` | `Ride* DartThrow` |
| `dry_run` | Mặc định bật: chỉ đọc, kiểm nguồn và đếm gói |

Muốn chuyển hết thì điền `*` vào cả ba ô.

1. Gói được chia đợt 4.000. Mỗi đợt là một commit đẩy lên nhánh tạm `migrate-dang-chay/atlas`, vì GitHub từ chối lần đẩy
   trên 2 GB.
2. Đủ các đợt thì `base/actors.zip` được ghép lại một lần từ kết quả cuối.
3. Script kiểm cả nhánh tạm: đủ PNG và ASTC, chỉ mục trỏ đúng, `content_tree.py publish` của ktmcli đạt.
4. Đạt thì nhánh PR mới nhận kết quả và PR mới được mở. Nhánh tạm bị xóa.

- **Bị ngắt** (hết giờ, lỗi mạng, bấm hủy): chạy lại với đúng ô nhập cũ. Lượt sau đi tiếp từ đợt đã đẩy, PR đang mở không bị
  đụng tới. Điền phạm vi khác thì script dừng và in phạm vi đang dở. Muốn bỏ phần dở thì xóa nhánh `migrate-dang-chay/atlas`.
- **Một gói lỗi** là cả lượt dừng, không có PR. Lý do nằm trong `manifest-*.json` của artifact.
- **PR còn mở** thì lượt sau thêm vào chính PR đó. Gói đã xong được bỏ qua, không có gì mới thì không tạo commit.
- **PR báo đụng độ** vì nhánh gốc đã đi tiếp: chạy lại workflow, script tự gộp chỉ mục và dựng lại gói có hình mới.

`publish` chỉ đọc nội dung của `index/`, `base/` và gói bộ áo mặc định. Vì vậy CI không tải bản đồ, quái, âm thanh mà thay bằng
file rỗng cùng tên khi kiểm.

Xem trước trên máy, không ghi gì:

```sh
python .github/scripts/character_sprites/godot_migrate.py Male/Armor --sets armor00 --dry-run --work <repo tạm> --out <thư mục>
```

## Bật, tắt và lùi bản

Client chỉ dùng ASTC khi `index/layers.json` trên nhánh `godot` có khóa dưới đây. Lượt xuất gói không đụng tới khóa này. Muốn đổi thì
chạy tay `switch-godot-astc.yml` với `on` hoặc `off`: workflow kiểm đủ gói rồi tạo một PR chỉ đổi khóa, chủ dự án duyệt PR đó.

```json
"textures": {"astc4x4": 1}
```

- Tắt ASTC: chạy workflow trên với `off`, merge PR rồi phát hành lại. Client quay về PNG.
- Lùi một PR: revert PR đó trên nhánh `godot` rồi phát hành lại. Tên gói trên CDN là mã băm nên cache không lẫn bản.
- Tạo lại từ nguồn: chạy tay `export-godot.yml` với đường dẫn bộ hoặc action.

## Đổi cấu hình hoặc công cụ

`profiles.json` giữ cách xếp và mức nén, `astcenc.json` ghim phiên bản astcenc kèm SHA-256. Hai file này áp dụng cho mọi
lượt chạy. Gói đã có trên nhánh `godot` vẫn được giữ nếu hình không đổi. Muốn nén lại thì chạy `migrate-godot.yml`
với ô `again`. Đổi cấu trúc gói thì tăng `VERSION` trong `bundle.py`, sau khi client đã đọc được version mới.

## Test

```sh
python -m unittest discover -s tools/godot_atlas
```
