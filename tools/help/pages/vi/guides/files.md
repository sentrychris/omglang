<!-- Translated from English page 037999ab. -->

# Tệp và thư mục

Những gì bạn tạo ra nằm trong thư mục cá nhân của bạn, và chương trình Tệp hiển thị nó.

Ai cũng có một thư mục như vậy: `/home/ada` là của Ada, và không ai khác xem được bên trong. Trong cửa sổ dòng lệnh, `~` là cách viết
của nó. Văn bản mới, ảnh chụp màn hình và những gì bạn giải nén cũng ở đó.

- **Tìm một thứ**: `Ctrl+F` trong [Tệp](../programs/files.md) tìm tên trong thư mục đang mở và mọi thư mục bên dưới. “Tìm cả trong nội
  dung tệp” trong menu Xem tìm văn bản theo những gì có trong đó.
- **Lấy lại một thứ**: những gì bạn vứt đi nằm trong thùng rác, ở bên trái trong Tệp, cho đến khi bạn dọn sạch. Kéo nó ra, hoặc chọn
  “Trả về chỗ cũ” bằng nút phải. `Ctrl+Z` hoàn tác việc bạn vừa làm.
- **Chọn chương trình khác** cho một loại tệp: nút phải, “Mở bằng”, “Chương trình khác”, rồi “Luôn dùng cho loại tệp này”.
- **Giải nén một tệp nén** (`.zip`, `.tar.gz` và các loại khác): nhấp đúp vào nó, hoặc “Giải nén tại đây”. “Nén” tạo ra một tệp nén.
- **Lấy thêm chỗ trống**: [Dung lượng đĩa](../programs/space.md) cho thấy cái gì chiếm nhiều chỗ nhất. Những gì trong thùng rác vẫn chiếm chỗ
  cho đến khi thùng rác được dọn sạch.

## Thẻ nhớ USB

Thẻ nhớ USB xuất hiện một lát sau khi cắm vào: Tệp hiển thị nó ở bên trái, và các tệp của nó
nằm trong `/media`. Trước khi rút ra, hãy bấm nút phải vào tên của nó ở đó và chọn “Tháo ra”:
một thông báo cho biết khi nào mọi thứ đã được ghi xong.

Các loại thẻ nhớ dùng FAT32 hoặc exFAT, hệ thống đọc và ghi được. Các tệp của Windows (NTFS) và
Linux (ext4, btrfs, XFS) thì chỉ đọc được. Các tệp của Windows thay đổi được sau khi chọn “Cho phép thay
đổi...” trong cùng trình đơn với “Tháo ra”. Nếu thẻ nhớ đã mã hóa, màn hình nền sẽ hỏi mật khẩu của
nó.

Chương trình [USB](../programs/sticks.md) xóa thẻ nhớ và mã hóa nó.

## Máy ảnh và điện thoại

Cắm thiết bị bằng cáp USB, rồi chọn "Hiện các tệp trong đó" trong thông báo hiện ra, hoặc tên của nó ở
bên trái trong chương trình Tệp. Điện thoại phải được mở khóa, và nó hỏi cáp dùng để làm gì: hãy chọn
truyền tệp, dù điện thoại của bạn gọi việc đó là gì. Sao chép ảnh từ đó vào thư mục của bạn như mọi tệp
khác.

Ảnh của hầu hết máy ảnh và điện thoại nằm trong thư mục `DCIM`. Điện thoại cũng nhận tệp, còn hầu hết máy
ảnh thì không. Nếu bạn đã sao chép gì đó vào điện thoại, hãy chọn "Tháo ra" trong trình đơn ở tên của nó
trước khi rút.

Trên các thiết bị này không có thùng rác: chương trình hỏi trước khi xóa hẳn thứ gì ở đó.

## Sao lưu

Đĩa có thể hỏng, và máy tính có thể bị mất cắp. Chương trình [Sao lưu](../programs/backup.md)
giữ các phiên bản cũ của tệp trên thẻ nhớ, cũng tự làm mỗi khi cắm thẻ, và lấy lại từng tệp.

## Tệp ẩn

Những tên bắt đầu bằng dấu chấm không được hiển thị. Các chương trình giữ cài đặt của mình trong đó, phần lớn ở `~/.config`. `Ctrl+H` cho hiện
chúng.

## Trong cửa sổ dòng lệnh

[ls](../commands/ls.md) cho thấy trong thư mục có gì, [cp](../commands/cp.md) sao chép, [mv](../commands/mv.md) di chuyển và đổi tên,
[find](../commands/find.md) tìm tệp và [grep](../commands/grep.md) tìm từ trong đó. [rm](../commands/rm.md) xóa ngay: nó không biết đến thùng
rác.
