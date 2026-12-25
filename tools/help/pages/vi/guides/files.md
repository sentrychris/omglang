<!-- Translated from English page ca6f91c3. -->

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

Thẻ nhớ USB xuất hiện một lát sau khi cắm vào: Tệp hiển thị nó ở bên trái, và các tệp của nó nằm trong `/media`. Trước khi rút ra, hãy chờ đến
khi mọi thứ được sao chép xong và thêm vài giây nữa: khi đó tất cả đã nằm trên thẻ.

Các loại thẻ nhớ đến 32 GB phần lớn dùng FAT32, hệ thống đọc và ghi được.

## Tệp ẩn

Những tên bắt đầu bằng dấu chấm không được hiển thị. Các chương trình giữ cài đặt của mình trong đó, phần lớn ở `~/.config`. `Ctrl+H` cho hiện
chúng.

## Trong cửa sổ dòng lệnh

[ls](../commands/ls.md) cho thấy trong thư mục có gì, [cp](../commands/cp.md) sao chép, [mv](../commands/mv.md) di chuyển và đổi tên,
[find](../commands/find.md) tìm tệp và [grep](../commands/grep.md) tìm từ trong đó. [rm](../commands/rm.md) xóa ngay: nó không biết đến thùng
rác.
