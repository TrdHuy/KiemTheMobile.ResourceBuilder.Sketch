# Trúc Giang Thôn

Concept bản đồ QA cho [#362](https://github.com/TrdHuy/KiemTheMobile/issues/362). Giang Tân Thôn là chuẩn đối chiếu. Pilot dùng mã đề xuất `a3_trucgiang`, ID QA sẽ được cấp khi đồng bộ catalog.

![Master concept](master-native.png)

Toàn map dự kiến là vùng an toàn. Cổng nam là điểm nối QA và vị trí xuất phát dự kiến ở phía trong cổng. NPC ở sân làng. Tuyến thử đi qua cầu phía đông, vòng quanh bờ hồ lên rừng trúc rồi trở về sân. Vùng nước và núi đá dự kiến chặn đường. Lớp tuyến đi dùng để duyệt bố cục. Tọa độ gameplay, vùng va chạm và cổng về sẽ được kiểm chứng riêng.

| Ảnh | Nội dung |
|---|---|
| [Bố cục có đánh dấu](evidence/layout.jpg) | Cổng, NPC, cầu, rừng trúc và tuyến đi dự kiến |
| [Giang Tân Thôn ghép 20 tile](evidence/map5-orientation.jpg) | ID 1–5 nằm ở hàng dưới |
| [Đối chiếu 1×](evidence/scale-1x.jpg) và [2×](evidence/scale-2x.jpg) | Cùng sprite và khung 550 × 340 mỗi ô, xem ở kích thước ảnh gốc |

## Nguồn và giới hạn

- Master nguyên bản `1402 × 1122`, xấp xỉ 5:4. Công cụ ImageGen tích hợp, mã phiên bản model cụ thể không được công cụ trả về. Dùng [prompt](prompt.txt) với bố cục mới và không đính kèm ảnh tham chiếu. SHA nằm trong [SHA256SUMS](SHA256SUMS).
- Gói map 5 từ thư mục build ktmcli `out/regions`, images SHA `4e1eb65b46703db1184db48214bfca8fb97037a8395e3ed8d0db9f80a9b9c939`, grid SHA `e124f05747c960bb8a80edd1b5891f73907ed4fc3166c6f2d72c485218ad5859`. Kích thước ảnh ghép là 10240 × 8192. So trực quan thấy các mốc đường, bậc đá và sân nối qua đường biên tile theo chiều đã đánh số.
- Sprite thật lấy từ `out/http/v3/actors.zip`, SHA `9172b690cb2bccc7e0dd66addea8ece0352c33f10a2c7b6d8f49b5dbb38e1d29`, lớp `FreeNormalStand` frame đầu. Ghép theo thứ tự vẽ và offset của ktmcli `79c39cb085f713b36dd51de8b6f8ce34d46c2006`. Dùng quy tắc zoom 1× mặc định, 2× gần nhất và anchor dọc tương ứng từ mã nguồn.
- Crop pilot lấy vùng tương ứng trên canvas dự kiến 10240 × 8192 bằng nội suy chỉ để xem tỷ lệ. So với map 5, hình pilot sáng và ấm hơn, góc nhìn trực diện hơn ở nhà và cầu. Mặt cầu lớn so với nhân vật và nền mềm rõ khi chiếu lên canvas đích.
- A1 đã ghép và xác minh hướng tile. Còn ảnh gameplay ktmcli ở hai mức zoom. A2 có master và sơ đồ. A3 có ảnh ghép tĩnh để Owner duyệt. Chất lượng cuối cần kiểm ở mốc upscale và trong game.

## Tái tạo

Yêu cầu Python, Pillow 10.2.0 và font DejaVu Sans. Dùng đúng các gói đã ghim SHA nêu trên.

```sh
python3 review.py <map5-images.zip> <actors.zip>
sha256sum -c SHA256SUMS
python3 check_native_pack.py <ktmcli-79c39cb/scripts> <map5-images.zip> <map5-grid.zip>
```

Kết quả thử định dạng CDN với `content_tree.py publish` ở ktmcli `79c39cb`.

```text
PASS 3 chỉ mục 4 tên 3 gói
PASS 20 native WebP, cả hai chỉ mục khớp SHA-256 và map 5 giữ nguyên byte ảnh
```

Gói ảnh thử có 20 tile WebP 2048² do script sinh. Chỉ mục fixture dùng chung grid map 5 để kiểm đọc đường dẫn và SHA. Phạm vi thử là publish một cây gói có cả ảnh native và legacy. Việc sửa bước tra Unity bundle, kiểm toàn catalog, kiểm phép chiếu va chạm và tải gói trên client thuộc các mốc tích hợp.

## Bản upscale

Xem [master 10240 × 8192 và ảnh so sánh Lanczos với FSRCNN](UPSCALE.md).
