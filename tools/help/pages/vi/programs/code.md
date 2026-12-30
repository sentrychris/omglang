<!-- Translated from English page ab752edb. -->

# OMG Code

Dành cho các chương trình OMG và dự án chứa chúng: nó chỉ ra lỗi ngay khi bạn viết, dựng và
chạy chương trình, và giúp bạn gỡ lỗi từng dòng.

“Mở thư mục…” trong trình đơn “Tệp” mở một dự án, “Dự án mới…” tạo một dự án. Các tệp nằm ở
bên trái. Cũng như trong
[trình soạn thảo văn bản](edit.md), văn bản chưa lưu sẽ lại có ở đó lần sau.

## Khi bạn viết

- `Ctrl+Space`: những tên có thể viết tiếp; `Enter` chọn một tên, và chúng cũng tự hiện ra
- `Ctrl+I`: tên ở chỗ con trỏ là gì; giữ con trỏ chuột trên một tên cũng cho biết điều đó
- `F8`, `Shift+F8`: vấn đề tiếp theo, vấn đề trước đó; `Alt+Enter` đề xuất cách sửa
- `Ctrl+Shift+I`: sắp xếp lại các dòng cho gọn

Đường đỏ dưới một từ là lỗi, đường vàng là chỗ nên xem lại.

## Tìm đến đúng chỗ

- `F12`: đến chỗ khai báo một tên, `Ctrl` cùng một lần nhấp cũng vậy; `Alt+Left` quay lại
- `Shift+F12`: mọi chỗ dùng tên đó
- `F2`: đổi tên, trong mọi tệp cùng lúc
- `Ctrl+P`: mở một tệp bằng vài chữ trong tên
- `Ctrl+Shift+O`, `Ctrl+T`: một tên trong tệp này, trong cả dự án
- `Ctrl+Shift+F`, `Ctrl+Shift+H`: tìm một đoạn văn bản trong mọi tệp, thay thế nó ở đó

## Chạy

- `F5`: chạy chương trình trong trình gỡ lỗi; `Ctrl+F5` chạy không cần trình gỡ lỗi
- `F7`: dựng thành một tệp tự chạy được
- `Shift+F5`: kết thúc chương trình
- `Ctrl+Shift+U`, `Ctrl+Shift+M`: những gì chương trình đã viết ra, mọi vấn đề

“Cửa sổ dòng lệnh” trong trình đơn “Xem” mở một shell trong thư mục của dự án. Ở phía trên, bạn chọn
chương trình cần chạy: chương trình bạn đang xem, hoặc luôn là một chương trình cố định.
“Đối số…” trong trình đơn “Chương trình” là các từ đứng sau tên chương trình.

## Trong trình gỡ lỗi

- `F9`: đặt điểm ngắt ở dòng này; chương trình dừng trước khi chạy dòng đó. Nhấp vào cạnh số
  dòng cũng vậy
- `F5`: chạy tiếp
- `F10`, `F11`, `Shift+F11`: đến dòng tiếp theo, vào trong hàm, ra khỏi hàm
- `F6`: tạm dừng

Khi chương trình đang dừng, thanh bên hiện các biến và cái gì đã gọi cái gì, còn con trỏ chuột
trên một tên cho thấy giá trị của nó. `F2` hoặc nhấp đúp vào một biến để đổi giá trị. “Điều kiện…” trong
trình đơn của điểm ngắt khiến nó chỉ dừng trong một số trường hợp, chẳng hạn khi `n > 100`. Trình gỡ lỗi
cũng dừng ở lỗi không được bắt, trước khi chương trình kết thúc.
[`omg-debug`](../commands/omg-debug.md) làm việc tương tự trong cửa sổ dòng lệnh.

## Với git

Màu bên cạnh văn bản cho biết dòng nào mới hoặc đã thay đổi kể từ commit gần nhất.
`Ctrl+Shift+G` liệt kê các tệp đã thay đổi; hãy đánh dấu những tệp thuộc cùng một việc, ghi
bạn đã làm gì, rồi commit bằng `Ctrl+K` và `Ctrl+Enter`. Trình đơn “Git” có các nhánh, lịch
sử, và đẩy commit lên cho người khác. Xem thêm ở lệnh [git](../commands/git.md).
