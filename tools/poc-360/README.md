# POC #360: thử Cutout / Baked Mesh cho Armor00 (A3)

Công cụ nghiên cứu cho [ticket #360](https://github.com/TrdHuy/KiemTheMobile/issues/360). Không nằm trong CI build
sprite và không đổi định dạng gói đang phát hành.

## Biến thể

| Tên | Nội dung |
|---|---|
| `S` | Baseline: cách xếp atlas hiện tại của `godot_export` |
| `T` | Cùng ảnh, xếp chặt theo hướng |
| `D` | Như `T`, dùng lại ảnh part giữa các frame bằng dịch nguyên pixel |
| `A` | Rigid, 48 ảnh tĩnh (6 part × 8 hướng) |
| `B` | Lưới 2D bake sẵn, 48 ảnh tĩnh |
| `C` | Lai: lưới 2D cộng thêm ảnh ở các frame sai lệch lớn |

Hậu tố `x` là nén ASTC 4×4. Hậu tố `m` là vẽ bằng lưới dựng sẵn, một draw call mỗi nhân vật.
Khung 0–9 là `FreeNormalStand`, 10–17 là `DartThrow`.

## Dữ liệu vào

Đặt `POC360` trỏ tới thư mục làm việc ngoài repo:

- `geometry/<action>.npz`: lưới và tư thế A3 xuất bằng `blender_geometry.py` từ cảnh của adapter.
- `ci/<action>.zip`: ZIP CI đã nghiệm thu; `ci46/`: ZIP của cả 46 action (cho `pkg46.py`, `reuse.py`).
- `iso/`: từng part render tách riêng bằng `iso.py`, để có đủ bề mặt bị part khác che.

## Chạy lại

```bash
cc -O3 -march=native -shared -fPIC raster.c -o raster.so -lm
export POC360=/duong/dan/lam-viec
python matrix.py && python matrix.py iso && python shift.py   # sai số khi dùng ảnh frame i cho frame j
python occl.py                                                # bề mặt bị che trong ZIP CI
python variants.py D-03 C-mesh-05                             # chọn ảnh, bake lưới, chấm IoU/SSIM/MAE
python pkg.py && python pkg46.py                              # gói cho harness Godot ở ktmcli
python score.py && python gif.py                              # chấm và dựng GIF từ ảnh Godot chụp
```

Bảng byte và phần kiểm clip:

```bash
python assets.py          # out/assets.csv; đổi out/clip/*.png sang ASTC bằng convert.gd của ktmcli rồi chạy lại lần hai
python sequence.py <ảnh do sequence.tscn của ktmcli chụp>   # vòng lặp, chuyển clip, đổi hướng, điểm gắn part
python zoom.py Tx <thư mục>   # phóng 4 lần đủ 144 ô để soi bằng mắt
python residue.py Tx          # lệch màu còn lại, mức nháy màu giữa hai frame, APNG cận cảnh
```

Cần `numpy`, `scipy`, `pillow`. `iso.py` và `blender_geometry.py` chạy bên trong Blender.
Harness Godot và script đo tablet nằm ở `scripts/poc_360` của repo `ktmcli`.
