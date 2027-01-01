# Hiệu ứng kỹ năng

Hình hiệu ứng kỹ năng trong game là sprite sheet, dựng từ shader và file thông số trong thư mục này. Shader là file nguồn, client không chạy shader.

File này là contract chung của ba nơi: công cụ và CI ở repo này, Effect Editor trong `tools/unity3d-preview-extension` của repo tổng, và gói hình client Godot đang đọc. Đổi contract thì mở PR riêng cho Owner duyệt. Ticket: [KiemTheMobile#410](https://github.com/TrdHuy/KiemTheMobile/issues/410).

```mermaid
flowchart LR
  V[chung/vat: hình vật thể] --> C
  S[chung/shader: shader dùng chung] --> C
  H[mon-phai: thông số từng skin] --> C
  X[Effect Editor] -->|Save tạo PR| H
  X -->|Save tạo PR| S
  C[CI: Godot vẽ từng khung] --> G[PNG + ASTC 4x4]
  G -->|PR| R[Client.Resources_001 nhánh godot]
  R --> K[ktmcli]
```

## Đặt file ở đâu

```text
Effect/
├── chung/                 dùng cho mọi phái, mọi skin
│   ├── shader/
│   └── vat/
├── mon-phai/
│   ├── vo-dang/
│   │   ├── goc/           skin mặc định, style A3
│   │   └── <skin>/        chỉ ghi phần khác skin gốc
│   └── dung-chung/goc/    hiệu ứng từ hai phái trở lên cùng dùng
├── quy-uoc/
└── cong-cu/
```

| Loại file | Chỗ đặt |
|---|---|
| Thông số một hiệu ứng | `mon-phai/<phái>/<skin>/<tên>.json` |
| Thông tin skin | `mon-phai/<phái>/<skin>/skin.json` |
| Shader của một họ hình (khiên, lửa, sét, vệt đạn…) | `chung/shader/<họ>.gdshader` |
| Hàm chung của shader | `chung/shader/chung.gdshaderinc` |
| Ảnh nhiễu dùng chung | `chung/shader/nhieu.png` |
| Khuôn vật thể shader đọc | `chung/vat/<vật>.png` |
| Tấm vật thể gốc và mô tả để vẽ lại | `chung/vat/nguon/` |
| Mẫu JSON và ví dụ | `quy-uoc/` |
| Nền và nhân vật để ghép GIF xem trước | `quy-uoc/xem/` |
| Công cụ vẽ, kiểm, đóng gói | `cong-cu/` |

- Tên thư mục phái: `thieu-lam`, `thien-vuong`, `duong-mon`, `ngu-doc`, `nga-my`, `thuy-yen`, `cai-bang`, `thien-nhan`, `vo-dang`, `con-lon`, `minh-giao`, `doan-thi`, và `dung-chung`.
- Hiệu ứng mới dùng lại shader có sẵn và chỉ thêm file JSON. Chỉ thêm shader khi không họ nào vẽ được hình đó.
- Mỗi file nguồn có một bản. Hình dựng ra không commit vào repo này.
- `cong-cu/` không ghi tên phái, tên skin, tên shader hay mã hiệu ứng.

## Skin

Mỗi phái có skin `goc` và có thể thêm nhiều skin khác. Thêm skin là thêm thư mục, không sửa công cụ hay CI. Tên thư mục là mã của skin và không đổi sau khi phát hành.

- `skin.json` có `phien_ban` và `ten`, thêm `mo_ta` nếu cần. Mẫu: [`quy-uoc/skin.schema.json`](quy-uoc/skin.schema.json).
- File trong skin khác `goc` trùng tên file gốc và chỉ ghi khóa thay đổi. Khóa không ghi lấy từ file gốc, trong `thong_so` cũng vậy.
- Đổi `shader` thì không kế thừa `thong_so` và `vat`, vì mỗi shader có thông số riêng. Phần không ghi lấy mặc định của shader mới.
- Không đổi được `ten`, `goi`, `huong` và `lap`.
- Hiệu ứng không có file trong skin thì dùng hình gốc.
- File gốc nằm ở `<phái>/goc/` hoặc `dung-chung/goc/`. Skin của một phái được đổi hiệu ứng dùng chung, và chỉ đổi cho phái đó. `dung-chung` chỉ có `goc`.
- Kế thừa một cấp, skin không kế thừa skin khác ngoài `goc`.

Ví dụ skin chỉ đổi màu: [`quy-uoc/mau/vo-dang/han-bang/`](quy-uoc/mau/vo-dang/han-bang/).

Client và server hiện chưa có chọn skin. Cho tới khi có ticket làm phần đó, CI vẽ, kiểm và đăng GIF cho skin khác `goc` nhưng không xuất gói sang `Client.Resources_001`.

## File thông số

Bảng dưới là file của skin `goc`. Mẫu: [`quy-uoc/hieu-ung.schema.json`](quy-uoc/hieu-ung.schema.json), file của skin khác theo [`quy-uoc/hieu-ung-skin.schema.json`](quy-uoc/hieu-ung-skin.schema.json). Ví dụ: [`quy-uoc/mau/`](quy-uoc/mau/).

| Khóa | Bắt buộc | Nghĩa |
|---|---|---|
| `phien_ban` | Có | `1` |
| `ten` | Có | Tên để người đọc, ví dụ `Cái Bang · Kiến Nhân Thân Thủ · nổ` |
| `goi` | Có | Các gói nhận hình này, không có `_<hướng>` và `.zip`. Hiệu ứng trùng hình thì ghi nhiều gói |
| `shader` | Có | Tên file trong `chung/shader/`, không có đuôi |
| `vat` | Không | Tên file trong `chung/vat/`, không có đuôi. Có khi và chỉ khi shader khai `uniform vat` |
| `khung` | Có | Số khung, 2–30. Mặc định khi tạo mới là 15 |
| `huong` | Có | `1` hoặc `16` |
| `lap` | Có | `true` khi client phát lặp |
| `o` | Có | Cạnh ô vẽ: 128, 256, 384, 512 hoặc 1024. Một điểm ảnh của ô là một điểm ảnh trong game ở mức phóng 1 |
| `co` | Không | Phóng cả hình quanh tâm, mặc định `1.0` |
| `lech` | Không | Dời tâm `[x, y]`, y hướng xuống, mặc định `[0, 0]` |
| `hat_giong` | Không | Số cho phần ngẫu nhiên, mặc định `0` |
| `thong_so` | Có | Giá trị của `uniform`, theo tên. Màu ghi `#rrggbb`. Không ghi thì lấy mặc định của shader |

- Tên file là gói đầu tiên trong `goi`, thay `/` bằng `-`: `skill/89/AnimFile4` thành `skill-89-AnimFile4.json`.
- Trong các thư mục `goc`, mỗi gói chỉ được một file nhận. Gói phải có sẵn trong chỉ mục của nhánh `godot`: pipeline này thay hình, không thêm mã mới.
- `lap` và `huong` phải khớp chỉ mục của client. File thông số không đổi được cách client phát.
- Khóa lạ, `uniform` không có trong shader, hoặc giá trị ngoài khoảng là lỗi.

## Shader

Shader phải chạy giống nhau trong Godot 4.7.2 (CI) và WebGL 2 (Effect Editor).

```glsl
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"

group_uniforms Tia_set;
uniform float tia_set : hint_range(0.0, 2.5, 0.01) = 1.0; // Độ sáng tia sét
uniform vec3 giua : source_color = vec3(0.24, 0.56, 0.95); // Màu chính
```

**Thông số chỉnh được** là `uniform` có đủ khoảng giá trị, mặc định và tên hiển thị ở ghi chú cuối dòng. Effect Editor sinh thanh kéo và ô màu từ ba thứ này, nên thêm thông số không phải phát hành lại extension.

- Kiểu cho phép: `float` với `hint_range`, `vec3` với `source_color`.
- `group_uniforms` chia nhóm trên bảng chỉnh.
- Số cố định của shader ghi bằng `const`, không khai `uniform`.

**`uniform` do công cụ đặt**, khai trong `chung.gdshaderinc`, không hiện trên bảng chỉnh:

| Tên | Nghĩa |
|---|---|
| `t` | Tiến độ 0 đến 1 |
| `hat_giong` | Lấy từ file thông số |
| `huong` | Góc bay theo radian. `0` là sang phải, tăng theo chiều kim đồng hồ trên màn hình |
| `nhieu` | Ảnh nhiễu, lặp hai chiều |
| `vat` | Khuôn vật thể, chỉ khai ở shader cần tới |

Thông số chung khai trong `chung.gdshaderinc`, shader nào cũng có: `toon` gom màu thành ba dải, `vien` là nét viền theo màu đậm của chiêu, `do_duc` độ đục, `do_sang` độ sáng, `do_ruc` độ rực màu, `mep_mem` độ mềm của mép, `do_nghieng` ngả cả hình xuống mặt đất.

**Shader nào cũng phải nhận đủ thông số chung.** Hình vẽ bằng `tong`, `lop`, `quang`, `net_sang` thì đã nhận sẵn phần các hàm đó dùng. Phần còn thiếu thì đưa cả hình qua `net_chung` ở bước cuối:

```glsl
COLOR = cuoi(net_chung(o, 1.0, 1.0, 1.0)) * COLOR.a;   // lần lượt bật toon, vien, mep_mem
```

- Thông số shader đã tự dùng thì ghi `0.0` để không ăn hai lần.
- `toon = 0`, `vien = 0`, `mep_mem = 0.72` trả lại đúng hình chưa qua `net_chung`. Nối hàm này vào shader đang dùng thì ghi `toon` và `vien` bằng `0` trong file thông số để hình đã duyệt không đổi.

**Độ nghiêng**

- `do_nghieng` nén chiều dọc của cả hình quanh gốc `diem`. `1` giữ nguyên, nhỏ hơn thì hình nằm xuống, lớn hơn thì hình dựng lên. Hàm `diem(UV)` đã tính sẵn, shader không phải làm gì thêm.
- Shader có cả phần nằm đất lẫn phần đứng thì khai thêm `nghieng` riêng cho phần nằm đất, để phần đứng không bị bẹt theo. Hai số nhân với nhau.
- Vòng, xoáy, trận đồ nằm trên đất nên có độ dẹt chung cuộc khoảng 0,60, không quá 0,70.

**Quy tắc viết**

- Lấy tọa độ bằng `diem(UV)`: điểm ảnh trong game, gốc là tâm hình, y hướng xuống. `co`, `lech` và `o` đã tính sẵn trong `UV`, shader không cần biết.
- Chỉ dùng `UV`, `COLOR`, `texture()` và hàm có trong cả GLSL ES 3.00 lẫn Godot. Không dùng `TIME`, texture màn hình, hay `#include` file khác ngoài `chung.gdshaderinc`.
- Số ngẫu nhiên lấy từ hàm `bam()` tính bằng số nguyên. Cách `fract(sin(x)*43758.5)` ra số khác nhau theo GPU.
- Kết quả là màu đã nhân alpha. `rgb` lớn hơn `a` là phần cộng sáng.
- Shader dùng cho 16 hướng tự xoay hình theo `huong`, hướng sáng giữ nguyên.
- Shader dùng cho hiệu ứng lặp phải cho hình ở `t = 1` trùng hình ở `t = 0`.

## Khuôn vật thể

PNG RGB: `R` là sáng tối của khối, `G` là khoảng cách tới mép với 0,5 là đúng mép và lớn hơn là bên trong, `B` bỏ trống. Vật nằm giữa ảnh, cạnh tối đa 512. Hai điểm của khuôn là một điểm ảnh trong game.

Vật có nhiều hướng và nhiều dáng, như người múa gậy, dùng **khuôn lưới**: một ảnh gồm 8 hàng là 8 hướng, mỗi cột là một dáng, các ô bằng nhau.

- Hàng 0 là hướng xuống, các hàng sau xoay theo chiều kim đồng hồ, mỗi hàng 45 độ. Hiệu ứng 16 hướng dùng hàng gần nhất.
- Mỗi hàng là một vòng lặp, dáng cuối nối về dáng đầu. Các hàng được bắt đầu ở dáng khác nhau.
- `B` là mặt nạ của phần tô riêng, như cây gậy. Chỗ gậy bị che ghi mức 0,13 để shader vẽ được bóng gậy liền nét.
- Ba điểm của khuôn là hai điểm ảnh trong game. Ô tối đa 384 × 384, cả ảnh tối đa 2048 × 3072.
- Số hàng và số cột khai bằng hằng `LUOI` trong shader dùng khuôn đó. File thông số không có khóa mới.

Vật thể vẽ thang xám theo đúng dáng hình gốc, nhiều vật một tấm. Shader tô màu, nên một khuôn dùng được cho nhiều chiêu. Owner xem tấm hình trước khi đưa vào chiêu.

## Vẽ khung

- Khung `i` trong `n` khung: hiệu ứng thường vẽ ở `t = (i + 0,5) / n`, hiệu ứng lặp vẽ ở `t = i / n`.
- Hướng `d` từ 0 đến 15 bay theo góc `90° + 22,5° × d` tính như `huong`: 0 là xuống, 4 sang trái, 8 lên, 12 sang phải. Đây là bảng hướng ktmcli đang dùng.
- Client giữ thời lượng: nổ và một vòng bay 0,5 giây, tan 0,5 giây, ra chiêu và trạng thái 1 giây. Số khung không đổi thời lượng. Âm thanh phát ở khung đầu nên không phụ thuộc số khung.

## Gói xuất ra

| Bản | Đường dẫn trên nhánh `godot` | Trong ZIP | Chỉ mục |
|---|---|---|---|
| PNG | `skill/<mã>/AnimFile<n>[_<hướng>].zip`, `effect/<mã>.zip` | `clip.png`, `poses.json`, `texture.json` | `index/spells.json`, `index/auras.json` |
| ASTC 4x4 | `astc4x4/` + đường dẫn trên | `clip.astc`, `poses.json`, `texture.json` | `index/spells.astc4x4.json`, `index/auras.astc4x4.json` |

- `AnimFile2` là đạn bay, `AnimFile3` là tan, `AnimFile4` là nổ.
- `poses.json`: mỗi khung là `[x, y, rộng, cao, dx, dy]`, `dx, dy` tính từ điểm đặt hiệu ứng.
- `clip.astc` và `texture.json` theo [định dạng version 1](../tools/godot_atlas/README.md#định-dạng-version-1). Dùng chung bộ xếp atlas và bộ nén ở `tools/godot_atlas`.
- `texture.json` của gói hiệu ứng có thêm khóa `nguon`: mã băm SHA-256 của mọi thứ quyết định hình (thông số đã ghép với file gốc, shader, khuôn, ảnh nhiễu và phiên bản công cụ). Client bỏ qua khóa này.
- Client trộn hình kiểu thường, nên công cụ đổi màu đã nhân alpha sang alpha thường với `a' = max(a, r, g, b)`. Quầng sáng vì vậy dịu hơn shader một chút. `a'` dưới 24/255 tắt dần, từ 8/255 trở xuống là trong suốt.
- Bảng trên là skin `goc`. Skin khác giữ chỗ ở `skin/<phái>/<skin>/` và `astc4x4/skin/<phái>/<skin>/`, bên trong cùng đường dẫn gói như trên, chỉ gồm gói có đổi, và có chỉ mục riêng để client chỉ tải khi cần. Định dạng chỉ mục chốt ở ticket chọn skin.
- Trong chỉ mục chỉ đổi các mục của gói có hình mới.
- Gói trên nhánh đích có `nguon` trùng thì CI không vẽ lại, giữ nguyên byte.

## CI

Workflow `export-effect-godot.yml` theo cách chạy của [UI](../README.md#đưa-ui-sang-client-godot) và [map](../README.md#đưa-map-sang-client-godot), riêng hiệu ứng không tạo PR nháp:

| Cách chạy | Kết quả |
|---|---|
| PR đang mở có đổi `Effect/` | Vẽ và kiểm các hiệu ứng bị ảnh hưởng, đăng GIF so hình lên PR |
| Merge vào `master`, hoặc **Run workflow** trên `master` | PR sang nhánh `godot` của `Client.Resources_001`, sẵn sàng duyệt |

Chỉ lượt chạy từ `master` được ghi sang `Client.Resources_001`, nên PR ở đó chỉ gồm hiệu ứng đã merge. Tiêu đề PR không ảnh hưởng tới cách CI chạy.

GIF so hình ở PR Sketch và PR sang `Client.Resources_001` có ba cột, từ trái sang:

1. **Hình gốc**: gói ở commit `e279dbecdaf84c152a2eee479fa9ded500ae3eee` của `Client.Resources_001`, trước hiệu ứng A3 đầu tiên. Commit này cố định, sửa bao nhiêu lần vẫn so với cùng một hình.
2. **Hình đang dùng**: gói đang có trên nhánh `godot`. Bỏ cột này khi nhánh `godot` vẫn là hình gốc.
3. **Hình mới**: vẽ từ PR hoặc từ `master`.

Sửa một shader, khuôn hay ảnh nhiễu là vẽ lại mọi hiệu ứng dùng nó, ở mọi skin. Sửa file gốc là vẽ lại cả các skin kế thừa file đó.

CI dừng và không tạo PR khi:

- file thông số, `skin.json` hoặc shader sai contract, hoặc skin đổi một hiệu ứng không có file gốc;
- thiếu gói, thiếu hướng, có khung trống ở giữa, hoặc hình chạm mép ô vẽ;
- hiệu ứng lặp nhảy hình ở chỗ nối nhiều hơn bước nhảy lớn nhất giữa hai khung liền nhau quá 15%;
- atlas có cạnh quá 2048, hiệu ứng nặng quá mức chặn, hoặc cả phái vượt quỹ bộ nhớ;
- hàm nạp của ktmcli không đọc được gói;
- PR hiệu ứng đang mở ở `Client.Resources_001` là PR nháp, vì có thể chứa hình chưa merge.

**Bộ nhớ** tính theo byte ASTC, tức phần RAM hình chiếm khi đã nạp, ghi bằng KB trong [`quy-uoc/tran.json`](quy-uoc/tran.json). Quỹ tính chung cho mỗi thư mục `<phái>/<skin>`, nên một chiêu được nặng hơn nếu các chiêu khác bù lại:

| Mức | Khóa | Giá trị | Khi vượt |
|---|---|---|---|
| Quỹ của phái | `trung_binh`, `it_nhat` | Số hiệu ứng × 600 KB, ít nhất tính 10 hiệu ứng | CI dừng, liệt kê các hiệu ứng nặng nhất |
| Một hiệu ứng, mức nên giữ | `canh_bao` | 600 KB; đạn 16 hướng 1024 KB cho cả 16 hướng | CI ghi ⚠ trong comment, vẫn đạt |
| Một hiệu ứng, mức chặn | `chan` | 1536 KB | CI dừng |

Hình gốc đã nặng quá 600 KB được liệt kê ở `kho_lon`: mức nên giữ bằng hình gốc, mức chặn là số lớn hơn giữa hình gốc và `chan`. Hiệu ứng ghi nhiều gói thì lấy hình gốc nhẹ nhất trong các gói đó.

Lùi bản bằng cách revert PR ở `Client.Resources_001`.

## Effect Editor

Nằm trong `tools/unity3d-preview-extension` của repo tổng.

- Mở được từ trang file `mon-phai/**/*.json`, `chung/shader/*.gdshader` trên `master`, và từ PR có đổi các file đó.
- Đọc file thông số, file gốc nếu là skin, shader, `chung.gdshaderinc`, ảnh nhiễu và khuôn tại cùng một commit. Hình cũ lấy từ nhánh `godot`.
- Chỉ ghi `Effect/mon-phai/**/*.json` và `Effect/chung/shader/*`. Không ghi thẳng vào `master`.
- **Tạo skin từ chiêu này** ghi file mới vào thư mục skin được chọn, chỉ gồm phần đã đổi, kèm `skin.json` nếu là skin mới.
- Sửa một file trong skin thì chỉ ghi phần khác file gốc. Thông số đưa về đúng giá trị gốc thì bỏ khỏi file.
- **Save & Create PR** tạo nhánh từ commit đang mở và PR vào `master`, tiêu đề bắt đầu bằng `[effect-godot]`. Mở từ một PR thì **Save to PR** thêm commit vào nhánh của PR đó.
- Commit trên GitHub đã đổi kể từ lúc mở thì không ghi, giữ bản đang sửa thành nháp.
- Hiện dung lượng ước tính của hiệu ứng đang mở so với mức nên giữ và mức chặn. Vượt mức nên giữ thì nhắc, vượt mức chặn thì phải xác nhận mới lưu.
- Shader lỗi biên dịch thì không lưu được. Trước khi lưu shader, editor liệt kê mọi hiệu ứng dùng shader đó.
- Khi lưu JSON chỉ đổi giá trị đã chỉnh, giữ nguyên thứ tự khóa và phần còn lại.
