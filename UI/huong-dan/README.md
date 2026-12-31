# Hướng dẫn người mới

[`tutorial.json`](../ThuyMac/asset/huong-dan/tutorial.json) là kịch bản hướng dẫn của KiemTheMobile#437: hiện câu nào, lúc nào, chỉ vào đâu. Sửa file này là đổi hướng dẫn, không phải build lại client. File nằm cạnh hình của nhóm `huong-dan` nên CI đóng cả hai vào `ui/huong-dan.zip`.

- Mỗi khung hình chỉ hiện một bước. Guide đứng trước thắng guide đứng sau, bước đứng trước thắng bước đứng sau.
- `when`: đủ tất cả thì được hiện. `done`: đủ một điều kiện là xong một lần. `times`: xong bao nhiêu lần thì thôi, `0` là nhắc mãi.
- `targets`: các chỗ cần chỉ theo thứ tự ưu tiên. Client chỉ vào chỗ đầu tiên đang thấy được.
- Bước mà người chơi có quyền lờ đi thì thêm `pathing` vào `done`, nếu không nó che các bước sau.
- Không đổi `id` sau khi phát hành, vì tiến độ trên máy người chơi lưu theo tên này.

`quy-uoc.json` là danh sách điều kiện, chỗ chỉ và tên bảng, chép từ contract của ktmcli (`game/tutorial/contract/scenario.gd`, `ui/contract/targets.gd`, `game/contract/view.gd`). Contract đổi thì chép lại.

Kiểm: `python UI/cong-cu/huong_dan.py` và `python -m unittest discover -s UI/huong-dan`.
