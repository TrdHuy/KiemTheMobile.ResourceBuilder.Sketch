# Thú cưỡi

Hình thú cưỡi trong game là sprite sheet dựng từ model 3D, style A3. Mỗi con thú là một thư mục `CharacterActionSet/Rider/Horse/horseNN`, xếp giống `CharacterActionSet/Male/Armor/armorNN`. Mã `horseNN` trùng mã hình client đang đọc. Hổ, hươu, kỳ lân cũng nằm trong `Horse` vì client dùng chung dãy mã này. Nam và nữ dùng chung.

File này là contract chung của công cụ ở repo tổng, CI ở repo này và gói hình client Godot. Đổi contract thì mở PR riêng cho Owner duyệt. Ticket: [KiemTheMobile#507](https://github.com/TrdHuy/KiemTheMobile/issues/507), thuộc EPIC [#122](https://github.com/TrdHuy/KiemTheMobile/issues/122).

```mermaid
flowchart LR
  C1[C1: một ảnh 8 mẫu] -->|Owner chọn| G[4 góc]
  G -->|CI1| A1[A1: GLB từ Rodin]
  A1 -->|gate model, Owner duyệt| B1[B1: thu-rig]
  M[M: động tác mẫu của loài] --> B2
  B1 --> B2[B2: thu-action, 8 action]
  B2 -->|CI2, Owner duyệt GIF| R[Client.Resources_001]
```

## Quy trình

| Bước | Việc | Đầu ra | Ai chốt |
|---|---|---|---|
| 1 | Vẽ concept, 8 mẫu trong một ảnh | C1 | Owner chọn mẫu |
| 2 | Vẽ 4 góc của mẫu đã chọn trong một ảnh, cắt thành 4 file | `concept/` | CI1, rồi Owner duyệt PR concept |
| 3 | Dựng model bằng Rodin | A1, file GLB trong release `models-3d` | `thu-rig --kiem`, rồi Owner duyệt model |
| 4 | `B1 = thu-rig(A1)` | `model.yml`, `rig.yml`, `parts.json`, `bundle-groups.json` | Gate của `thu-rig` |
| 5 | `B2 = thu-action(B1, A1, M)` | 8 file `actions/*.action.yml` | CI2 |
| 6 | PR model và động tác | Sprite và GIF trên PR | Owner duyệt GIF |

Mỗi con có hai PR: PR concept (bước 2) và PR model (bước 4 đến 6). Bước sau chỉ chạy khi bước trước đã chốt.

## Đặt file ở đâu

```text
CharacterActionSet/Rider/
├── README.md
├── Baseline3D/                  chuẩn chung, như Male/Baseline3D
│   ├── actions.json             số khung và nhịp của 8 động tác
│   └── <loài>/                  M, làm một lần cho mỗi loài
│       ├── skeleton.yml         bộ xương nghỉ
│       └── actions/<Action>.action.yml
└── Horse/
    └── horse01/                 như Male/Armor/armor00
        ├── concept/             front.png, back.png, left.png, right.png
        ├── model.yml
        ├── rig.yml
        ├── parts.json
        ├── bundle-groups.json
        └── actions/
            ├── <Action>.action.yml
            └── <Action>.render.json
```

| | Nhân vật | Thú cưỡi |
|---|---|---|
| Một bộ | `Male/Armor/armor00` | `Rider/Horse/horse01` |
| Chuẩn 3D | `Male/Baseline3D` | `Rider/Baseline3D/<loài>` |
| Ảnh concept | `front`, `side`, `back` | `front`, `back`, `left`, `right` |
| `legacy-adapter.yml` | có | không có, thú thay cả con nên không ghép lẫn với hình cũ |
| Gói trong client | `character/Male/Armor/armor00` | `character/Rider/horse01` |

- Mọi file dùng cùng tên và cùng định dạng với nhân vật. Trong `model.yml`, `rebuild.template` là `kiemthe-mount-v1` và có thêm khóa `species` ghi tên thư mục loài, ví dụ `ngua`.
- GLB, sprite và ảnh C1 không commit vào repo.

## Cỡ, trục và chỗ ngồi

Đơn vị BU, cùng camera `View_S` và nét A3 với nhân vật. Đầu thú về −Y, trục +Z lên, chân chạm Z = 0.

Hình người và hình thú là hai gói riêng. Một dáng cưỡi dùng cho mọi con thú, nên chỗ ngồi của mọi con phải giống nhau:

- Mặt yên cao **1,56 BU** tại Y = 0, lệch tối đa −0,03 đến +0,06.
- Yên đi theo đúng đường chuyển động của hông người trong từng khung của từng động tác.
- `thu-rig` tự phóng model cho đúng độ cao yên. Thú thấp hoặc cao hơn thì chỉnh chân, không đổi dáng người.

## Xương

Mỗi loài có một bộ xương trong `Baseline3D/<loài>/skeleton.yml`. Loài bốn chân nào cũng phải có các xương sau, đúng tên:

| Phần | Xương |
|---|---|
| Thân | `Root`, `Pelvis`, `Spine`, `Chest`, `Saddle` |
| Cổ, đầu | `Neck1`, `Neck2`, `Head` |
| Đuôi | `Tail1` đến `Tail4` |
| Chân trước, thêm `.L` hoặc `.R` | `FrontUpper`, `FrontLower`, `FrontCannon`, `FrontHoof` |
| Chân sau, thêm `.L` hoặc `.R` | `HindUpper`, `HindLower`, `HindCannon`, `HindHoof` |

Loài có sừng, bờm lớn hoặc cánh được thêm xương phụ. `Saddle` cứng, yên và chăn không bị bóp méo.

## Ba lớp hình

Client xếp người xen giữa ba lớp nên phải cắt đủ cả ba ở mọi khung:

| Mã | Tên | Phần |
|---:|---|---|
| 12 | `HORSEFONT` | Đầu, cổ, ngực, hai chân trước |
| 13 | `HORSEMID` | Yên, chăn và phần thân nằm dưới chăn |
| 14 | `HORSEBACK` | Mông, hai chân sau, đuôi |

Cắt bằng hai mặt phẳng ở mép trước và mép sau của chăn, khai trong `parts.json`. Mặt phẳng đi theo xương `Saddle`. Ba lớp ghép lại phải giống hệt hình cả con. Giữ nguyên tên `HORSEFONT` vì client đang dùng tên đó.

## Tám động tác

Số khung và nhịp lấy theo dáng cưỡi của người, ghi ở [`Baseline3D/actions.json`](Baseline3D/actions.json):

| Động tác | Khung | Mỗi khung | Lặp |
|---|---:|---:|---|
| `RideNormalStand` | 12 | 80 ms | có |
| `RideWalk` | 12 | 40 ms | có |
| `RideRun` | 10 | 50 ms | có |
| `RideCut` | 14 | 70 ms | không |
| `RidePuncture` | 12 | 80 ms | không |
| `RideMagic` | 12 | 80 ms | không |
| `RideWound` | 6 | 170 ms | không |
| `RideDie` | 15 | 30 ms | không |

Hình gốc của `horse23` (`RideNormalStand`, `RideMagic`) và `horse26` (`RidePuncture`) có 13 khung. Bản mới dùng 12 khung như người.

Động tác mẫu M được dựng theo hình gốc của một con đại diện và Owner duyệt một lần cho mỗi loài. Loài `ngua` lấy `horse01` làm đại diện.

File action của từng con trỏ về M, theo định dạng `schema_version: 2` của nhân vật:

```yaml
schema_version: 2
client_action: RideRun
model_ref: ../model.yml
animation_ref:
  source: ../../../Baseline3D/ngua/actions/RideRun.action.yml
```

Con nào có động tác gốc khác M thì ghi action đầy đủ của riêng nó.

## Bốn script

`thu-rig` và `thu-action` nằm trong skill `agent-designer` của repo tổng, CI ghim theo commit. CI1 và CI2 nằm ở `.github/scripts/rider/`. Không script nào ghi sẵn mã con thú hay tên loài. Cùng đầu vào phải cho cùng đầu ra.

### CI1 · kiểm 4 góc

Chạy trên PR có file trong `Rider/Horse/horseNN/concept/`. Mỗi ảnh là PNG vuông, từ 1024 px, nền trơn hoặc trong suốt, cùng tỉ lệ và cùng đường chân đất.

| Kiểm | Trượt khi |
|---|---|
| Đủ góc | Thiếu file, sai cỡ, hình chạm mép |
| Cùng tỉ lệ | Chiều cao con thú ở 4 góc lệch nhau |
| Hai bên | Bóng bên trái và bên phải không đối xứng |
| Chân | Góc trước và sau không thấy khe giữa hai chân, góc nghiêng không thấy khe giữa chân trước và chân sau |
| Đuôi | Đuôi dính chân sau ở góc nghiêng |
| Chỗ ngồi | Lưng và yên sai chỗ so với chiều dài thân, hoặc có vật cao che chỗ ngồi |

### `thu-rig`

`thu-rig <horseNN> --glb <file> --species <loài>` ghi `model.yml`, `rig.yml`, `parts.json`, `bundle-groups.json`. Thêm `--kiem` thì chỉ kiểm GLB và dựng ảnh ghép người, không ghi file.

| Kiểm | Trượt khi |
|---|---|
| GLB | Không đủ 4 cụm chân tách rời, đuôi dính chân, thiếu texture |
| Chỗ ngồi | Mặt yên ngoài khoảng cho phép |
| Xương | Thiếu xương bắt buộc, khớp nằm ngoài thân |
| Trọng số | Kéo một chân làm chân khác hoặc yên biến dạng |
| Ba lớp | Ghép lại khác hình cả con |

### `thu-action`

`thu-action <horseNN>` áp 8 động tác của M lên con thú, chỉnh chân theo độ dài thật, ghi 8 file `*.action.yml` và `*.render.json`. Thêm `--kiem` thì chỉ kiểm.

| Kiểm | Trượt khi |
|---|---|
| Đủ động tác | Thiếu file, sai số khung hoặc nhịp |
| Móng chạm đất | Móng đang chống bị trượt hoặc lún xuống đất |
| Chỗ ngồi | Yên lệch khỏi hông người ở bất kỳ khung nào |
| Khớp | Gập ngược hoặc quá giới hạn của loài |
| Vòng lặp | Chỗ nối nhảy hơn các khung khác |

### CI2 · dựng và đăng GIF

Chạy trên PR có tag `[sprite-build]` sửa model hoặc action trong `Rider/Horse/`. CI dựng đủ 8 động tác × 8 hướng, chạy lại hai bộ kiểm trên, rồi đăng **một** comment và cập nhật chính comment đó ở các lượt sau:

- Mỗi động tác một GIF 8 hướng, 4 cột: hình gốc, A3, A3 có người Legacy, A3 có người A3.
- Bảng kết quả kiểm của từng động tác, kèm ảnh khung bị lỗi.
- Link ZIP sprite.

CI2 còn kiểm trên hình đã dựng: đủ ba lớp ở mọi khung, không chạm mép ô, không hở nền giữa ba lớp, chân không biến mất.

Ngưỡng số của mọi phép kiểm đặt trong `Baseline3D/tolerances.yml`, như nhân vật. File này thêm cùng PR script, sau khi đo trên `horse01`. Nới ngưỡng cần Owner duyệt.

## Thống kê mỗi bước

Xong mỗi bước, agent ghi vào sổ của con thú đó: số lần gọi Codex vẽ ảnh, số ảnh nhận được, số lần gọi Rodin và token Claude. Lần gọi hỏng hoặc dừng giữa chừng vẫn tính. Mô tả PR phải có bảng này cho các bước đã làm.

## Đưa vào game

Merge vào `master` thì CI mở PR vào nhánh `godot` của `Client.Resources_001`, thay các gói `character/Rider/horseNN`. Giữ nguyên tên gói, tên lớp, số hướng và điểm neo nên client không phải sửa. Không mở PR thẳng vào `Client.Resources_001`.
