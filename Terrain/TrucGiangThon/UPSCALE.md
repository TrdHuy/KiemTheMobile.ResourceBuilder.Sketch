# Upscale Trúc Giang Thôn

Master concept đã được Owner duyệt. Bản đề xuất duyệt sau upscale là [master-upscaled.png](master-upscaled.png), PNG RGB lossless, 10240 × 8192. Ảnh nguồn 1402 × 1122 được phóng đồng tỷ lệ đến 10236 × 8192. Hai cột ngoài cùng ở mỗi bên lặp lại màu biên để đủ kích thước canvas và giữ toàn bộ bố cục.

## So sánh

- [Crop 100%, mỗi pixel ảnh ra tương ứng một pixel trong bản so](evidence/upscale-1x.png).
- [Cùng tâm crop tại tỷ lệ 2× để mô phỏng zoom gần](evidence/upscale-2x.png).

| Phương pháp | Quan sát | Thời gian xử lý ảnh | PNG |
|---|---|---:|---:|
| Lanczos | Nền đất và mặt nước đều hơn. Mái ngói, thân trúc và bậc thềm vẫn mềm khi xem gần. | 0,96 giây | 74.922.009 byte |
| FSRCNN 4× rồi Lanczos | Viền mái và bậc thềm sắc hơn. Có vệt ngang nhẹ ở đất và nước, rìa trúc thô hơn. | 3,48 giây | 81.721.894 byte |

Đo một lượt trên Intel Core i5-12400F, chưa tính thời gian ghi PNG. Hai phương pháp xử lý toàn bộ ảnh trong một lượt. Chọn Lanczos vì mặt đất, nước và nét chuyển sáng đồng đều hơn. Cả hai bản vẫn mềm ở vùng ít chi tiết khi xem 2×. Bản đề xuất dùng pixel từ phép nội suy, chưa retouch. Ảnh crop dùng để duyệt chất lượng trước khi cắt tile.

## Tái tạo

Dùng Pillow 10.2.0, opencv-contrib-python-headless 4.12.0.88, Python 3.12 và DejaVu Sans. Lấy [FSRCNN_x4.pb tại commit đã ghim](https://github.com/Saafke/FSRCNN_Tensorflow/blob/6a4812c4ef1c4f5947d79beafa32a05a6eb4a94d/models/FSRCNN_x4.pb), SHA-256 `5c68d18db561aed8ead4ffedf1b897ea615baaf60ebf6c35f8e641f8fa4a21bf`. Trọng số chỉ cần để chạy so sánh. File đầu ra `master-lanczos.png` tương ứng với `master-upscaled.png`.

```sh
python3 upscale.py master-native.png FSRCNN_x4.pb /tmp/truc-giang-upscale
sha256sum -c SHA256SUMS
```

SHA-256 bản FSRCNN để đối chiếu là `c9cdb39e61cf501a0a2f5696e4ec14ccb4248bae708f131daa91c72ccbf767e5`.

## Ghép sprite trên master upscale

Cùng sprite A3, offset và khung 550 × 340 với ảnh đối chiếu map 5. Ảnh pilot lấy trực tiếp từ PNG 10240 × 8192 ở sân làng, cầu đá và rừng trúc. Các tấm này là ảnh tĩnh.

- [Ghép ở zoom 1×](evidence/upscaled-sprite-1x.png)
- [Ghép ở zoom 2×](evidence/upscaled-sprite-2x.png)

```sh
python3 review.py <map5-images.zip> <actors.zip> --upscaled master-upscaled.png
```
