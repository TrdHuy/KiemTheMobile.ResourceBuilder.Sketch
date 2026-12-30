# Công cụ hiệu ứng

| File | Việc |
|---|---|
| `nguon.py` | Đọc nguồn, ghép skin với file gốc, kiểm theo [contract](../README.md), tính mã băm |
| `ve.py`, `godot/ve.gd` | Vẽ khung bằng Godot 4.7.2, chạy bằng CPU để máy nào cũng ra như nhau |
| `goi.py` | Kiểm hình, xếp atlas, đóng gói PNG và ASTC 4x4 |
| `xem.py` | GIF hình cũ và mới |
| `khuon.py` | Cắt vật thể từ tấm `chung/vat/nguon/` thành khuôn cho shader |
| `godot/kiem_client.gd` | Nạp thử gói bằng hàm của ktmcli |
| `dung.py` | Dựng ở máy |

CI gọi các file này qua `.github/scripts/character_sprites/effect_godot_export.py`.

## Dựng ở máy

```bash
pip install 'Pillow==12.2.0' 'numpy==2.4.6' 'jsonschema==4.26.0'   # thêm scipy nếu chạy khuon.py
GODOT=$(python3 Effect/cong-cu/cai_godot.py ~/.cache/ktm-godot)
ASTCENC=$(python3 tools/godot_atlas/texture_compress.py install ~/.cache/ktm-astcenc)

python3 Effect/cong-cu/dung.py --kiem                      # chỉ kiểm nguồn
python3 Effect/cong-cu/dung.py --godot "$GODOT" --astcenc "$ASTCENC" --ra /tmp/effect 'vo-dang/*'
```

Máy không có màn hình cần `xvfb-run`. Thư mục `--ra` có các gói theo đường dẫn trên nhánh `godot` và một GIF cho mỗi hiệu ứng.

Đổi `ve.gd`, `ve.py` hoặc `goi.py` làm hình ra khác thì tăng `PHIEN_BAN` trong `nguon.py`, nếu không CI giữ gói cũ.
