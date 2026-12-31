# Làng Bến Trúc (map 5) phong cách A3

Map vẽ mới hoàn toàn, thay cho Giang Tân Thôn. Mã map 5 và `jiangjincun` trên server giữ nguyên. Cỡ trong game 5300×3680 px, nhân vật A3 cao 99 px, ô va chạm 20 px.
Ticket: [#362](https://github.com/TrdHuy/KiemTheMobile/issues/362). Quy trình dựng: skill `kiemthe-map-2d` ở repo tổng.

| Đường dẫn | Nội dung |
|---|---|
| `map.json` | Khai báo của map: cỡ, NPC, cổng, vùng va chạm chỉnh tay, cây, hiệu ứng |
| `nguon/lang.blend`, `bo_cuc.py`, `khoi.png` | Khối 3D, bố cục và khung dùng để vẽ |
| `nguon/tranh/<cột>-<hàng>.webp` | Tranh gốc 9440×6560, không mất dữ liệu, cắt ô 2048 từ góc trên bên trái |
| `lay/nen-tach.webp` | Phần nền thay vào chỗ đã bỏ cây, cờ, lau. Chỗ trong suốt là giữ tranh gốc |
| `lay/<tên>.webp`, `lay/lay.json` | 92 vật nền trong suốt và vị trí: 87 vật lay, 5 mảnh lan can cầu |
| `nguon/lan_can.py` | Cắt lan can trước của cầu từ nền ra `lay/lan-can-*.webp` và ghi vào `lay.json` |
| `hieu-ung/` | `mask.webp`, `huong.bin`, `effects.json` |
| `server/` | `Obs.txt`, `Blur.txt`, `Obs.xml`, `npcs.xml`, `teleports.xml` cho `Config/MapConfig/jiangjincun`, và `diem-vao.json` |

## Cỡ map

Tranh gốc 9440×6560 được thu **một lần** với tỉ lệ `ty_le` 0,5625, hai chiều như nhau, ra 5310×3690. Cỡ này lẻ nửa ô va chạm, nên cắt 10 px ở mép phải và 10 px ở mép dưới còn 5300×3680 (`xuat`), tức 265×184 ô. Cắt hai mép này thì tọa độ gốc trên bên trái không phải dời.

- Thu theo map: hình, vật lay và chỗ chân, nước, khói, đèn, bán kính hoa rơi, NPC, cổng, lề camera (`le_camera`), khoảng cách của điểm boss.
- Giữ nguyên: nhân vật 99 px, ô va chạm 20 px, vùng hút của cổng 100 px.
- `Obs.txt`, `Blur.txt` dựng lại từ khối 3D và các đa giác `va_cham` theo ô 20 px của cỡ mới, không phóng từ lưới cũ.
- Nhân vật luôn vẽ đè lên tranh nền, nên ô có lan can, mái, thành, đá phải chặn từ mép trên của vật. Cầu đá: mỗi cột đúng 3 ô, chặn từ tay vịn trước trở xuống ([#401](https://github.com/TrdHuy/KiemTheMobile/issues/401)).
- `nguoi_px` là cỡ người lúc dựng khối 3D, đổi số này thì khối 3D lệch khỏi tranh. Muốn đổi cỡ map thì chỉ đổi `ty_le`, `xuat`, `le_camera` rồi dựng lại.

## Hai hệ tọa độ

- `server/` dùng pixel map, gốc ở góc **dưới** bên trái, Y hướng lên.
- `lay/` và `hieu-ung/` dùng pixel map, gốc ở góc **trên** bên trái, Y hướng xuống. Đổi qua lại: `y_server = 3680 - y`.

## `layers.zip` trong game

`t<n>.webp` là ô nền đã bỏ cây, dùng thay ô cùng số trong `images.zip`. Số ô không có trong gói thì dùng ô của `images.zip`.

`effects.json`:

| Khóa | Nghĩa |
|---|---|
| `lay` | Vật lay: `f` tên hình, `x y w h` khung hình, `cx cy` chỗ chân, `loai` là `cay`, `tre`, `lau`, `co`, `lan-can`; `hoa` là cây hoa, `dinh` là hàng ảnh nối với cán cờ, từ đó xuống mới bay |
| `ti_le` | `mask.webp` nhỏ hơn map bao nhiêu lần. Kênh R là độ phủ của nước, 0 là không có. Kênh G là tốc độ chảy, dưới 8 (0,03) là mặt ao đứng yên chỉ gợn nhẹ. Chỗ R bằng 0 thì G là biên độ lay lá của cách cũ, bỏ qua khi đã vẽ vật lay |
| `huong` | `[rộng, cao, cỡ ô]` của `huong.bin`: mỗi ô hai số int16, cos và sin của hướng chảy nhân 32767 |
| `khoi`, `den` | Chỗ nhả khói `[x, y]` và chỗ đèn `[x, y]` |
| `hoa` | Chỗ rơi cánh hoa `[x, y, bán kính]` |
| `o`, `o_dong` | Cỡ ô hiệu ứng và danh sách ô `[cột, hàng]` có nước hoặc lá. Ô ngoài danh sách không cần vẽ lớp nước |

- Vật lay xếp trước sau với nhân vật theo `cy`. Gốc đứng yên, chỉ phần trên 24% chiều cao đung đưa.
- Bản mẫu chạy được: `hieu-ung.js` trong skill `kiemthe-map-2d`.

## Lan can cầu

Lan can trước của cầu đá là 5 vật loại `lan-can`, mỗi nhịp một mảnh, để che chân người đứng sát lan can ([#401](https://github.com/TrdHuy/KiemTheMobile/issues/401)). Client không biết loại này nên vẽ đứng yên, không lay, không mờ và ghi log `SCENERY_KIND` một lần.

- Hình là đúng điểm ảnh của nền đã bỏ cây, khe giữa các thanh trong suốt. Nền **vẫn giữ** lan can, khác với cây.
- `cy` của từng mảnh nằm giữa ô đi được trên cầu và ô đi được phía trước cầu: người trên cầu bị che, người đứng ngoài phía trước thì che lan can. Đổi lưới quanh cầu thì xem lại `PIECES`.
- Tranh, `nen-tach.webp` hoặc `ty_le` đổi thì chạy lại `python Terrain/LangBenTruc/nguon/lan_can.py`. Tọa độ trong file đo trên cỡ 5300×3680, đổi `ty_le` thì phải đo lại.
- Lan can sau không tách: người trên cầu luôn đứng trước nó, còn ô đi được phía sau chỉ chạm tới quả cầu đá trên trụ đầu cầu. Lưới có vài ô lấn lên chân trụ, tách ra thì chân người đứng ở đó bị che nhầm.
- Người chơi tắt "Chất lượng hiệu ứng" (0) thì client không vẽ lớp vật, chân lại đè lên tay vịn như trước.

## `server/diem-vao.json`

| Khóa | Chỗ dùng trên server |
|---|---|
| `hoi_sinh` | Giữa làng, cho hồi sinh, về thành và Truyền Tống Phù (Truyền Tống Phù hiện là `5237, 2910`) |
| `xa_phu` | Đích Xa Phu và AutoPath tới map 5, hiện là `6141, 2227` |
| `con_lon_ho_phap` | `ConLonHoPhap.lua`, hiện là `2750, 3090` |
| `tu_map` | `ToX, ToY` của cổng về map 5, khóa là mã map xuất phát |
| `hoi_dap_24` | 24 điểm của `KnowledgeChallenge.xml` |
| `boss` | Hai điểm của map 5 trong `KT_Monster/WorldBoss.xml`, theo đúng thứ tự trong file đó. Script tạo gói không đọc khóa này |

## Bật map trong game

Khóa `thay` trong `map.json` cho map này thay map cùng `map_id` đang chạy trong game. Không có khóa này thì CI chỉ xuất gói, game không đổi.

| Khóa | Nghĩa |
|---|---|
| `ten` | Tên cũ. CI đổi mọi chỗ có tên này trong `base/world.zip` và tên cổng ở map khác sang `ten` của map |
| `goi` | Thư mục gói cũ trong `map/` ở repo Resources. Gói cũ được giữ nguyên |
| `cu` | Cỡ map cũ. Khác với bảng trong game thì CI dừng |
| `diem` | Tọa độ cũ của các điểm tới dùng chung, khóa trùng với `diem-vao.json`. Tọa độ mới lấy từ file đó |

CI cũng thêm khóa `layers` vào `index/map/<map_id>.json`, trỏ tới `layers.zip`. Client có hiệu ứng map đọc gói cây và nước từ khóa này, client cũ bỏ qua.
CI ghi từng giá trị cũ và mới vào `map/<goi>/thay.json`. Bỏ khóa `thay` rồi merge thì CI trả lại đúng các giá trị cũ.
Lưới và cổng phải lên CDN cùng lúc với `server/` trên GameServer.
