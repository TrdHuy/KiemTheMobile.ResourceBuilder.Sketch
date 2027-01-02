# Phong Đô (map 118) phong cách A3

Cỡ trong game 8600×7700 px, nhân vật A3 cao 99 px, ô va chạm 20 px. Dựng bằng skill `kiemthe-map-2d` ở repo tổng.

| Đường dẫn | Nội dung |
|---|---|
| `map.json` | Khai báo của map: cỡ, cổng, NPC, bãi quái, vùng va chạm chỉnh tay, số đo tỷ lệ, hiệu ứng |
| `nguon/` | Khối Blender `lang.blend`, bố cục `bo_cuc.py`, khung `khoi.png`, ảnh `master.png` đã duyệt, tranh không mất dữ liệu cắt ô 2048 trong `tranh/` |
| `lay/` | `nen-tach.webp` là nền đã bỏ cây, 253 vật nền trong suốt và vị trí trong `lay.json` |
| `hieu-ung/` | `mask.webp`, `huong.bin`, `effects.json` |
| `server/` | File cho `Config/MapConfig`, `quai.json` là tên quái cho gói client, `diem-vao.json` là chỗ đứng khi đi vào từ map khác |

`server/` dùng pixel map gốc **dưới** bên trái, Y hướng lên. `lay/` và `hieu-ung/` dùng gốc **trên** bên trái. Đổi qua lại: `y_server = 7700 - y`.

Trong `lay.json`, vật loại `che` là nhà, tường, cột đèn, tượng cắt từ chính tranh nền để che người đứng sau; nền vẫn giữ hình này. Có `ro: true` là vật mảnh, không cần làm mờ khi có người đứng sau.

Map chưa đổi trong game cho tới khi `map.json` có khóa `thay` và client, server cùng chuyển.
