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
script ghép lại file này trong cùng commit, cho cả hai workflow. Cách ghép là lệnh `content_tree.py outfit` của ktmcli, ghim
theo `COMMIT` trong `.github/scripts/character_sprites/godot_outfit.py`. ktmcli đổi cách ghép hoặc đổi danh sách action thì
đổi commit ghim.

## Chuyển gói đang có

Chạy tay `migrate-godot.yml`. Nguồn là chính gói trên nhánh `godot`, không cần Blender. Mỗi nhóm một PR.

| Ô nhập | Ví dụ |
|---|---|
| `group` | `Male/Armor`, `Rider`, `Male/* Female/*`, `*` |
| `sets` | `armor00 armor1*` |
| `actions` | `Ride* DartThrow` |
| `dry_run` | Mặc định bật: chỉ đọc, kiểm nguồn và đếm gói |

- Một gói lỗi là cả nhóm dừng, không có PR. Lý do nằm trong `manifest.json` của artifact.
- Chạy lại thì bỏ qua gói đã xong. PR của nhóm còn mở thì được cập nhật, không mở PR mới.
- Các nhóm dùng chung file chỉ mục, nên merge PR của một nhóm xong thì PR nhóm khác có thể báo đụng độ. Chạy lại workflow cho
  nhóm đó, script tự gộp.

Xem trước trên máy, không ghi gì:

```sh
python .github/scripts/character_sprites/godot_migrate.py run Male/Armor --sets armor00 --dry-run --work <repo tạm> --out <thư mục>
```

## Bật, tắt và lùi bản

Client chỉ dùng ASTC khi `index/layers.json` trên nhánh `godot` có khóa dưới đây. Không script nào tự thêm khóa này, chủ dự án
duyệt rồi mới thêm bằng một PR riêng.

```json
"textures": {"astc4x4": 1}
```

- Tắt ASTC: xóa khóa `textures` rồi phát hành lại. Client quay về PNG.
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
