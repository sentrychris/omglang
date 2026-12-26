<!-- Translated from English page 6cd4b5ca. -->

# USB

Mở, tháo ra, xóa và mã hóa các thẻ nhớ USB đang cắm.

Chọn một thẻ trong danh sách rồi bấm một trong các nút bên dưới:

- **Hiện các tệp**: mở thẻ nhớ trong [Tệp](files.md)
- **Tháo ra**: ghi xong mọi thứ và cho biết khi nào có thể rút thẻ, hoặc rằng một chương trình
  còn đang dùng nó
- **Mở…**: cho thẻ nhớ đã mã hóa, sau khi gõ mật khẩu. Nếu Windows đã mã hóa nó (BitLocker) thì
  khóa khôi phục cũng mở được, và các tệp chỉ có thể đọc
- **Mật khẩu…**: đặt mật khẩu khác cho thẻ nhớ đã mã hóa
- **Xóa…**: làm mới thẻ nhớ. **Mọi thứ trên đó sẽ mất.** Chương trình hỏi tên và định dạng

Định dạng là FAT32 hoặc exFAT. Thiết bị nào cũng đọc được FAT32, nhưng mỗi tệp chỉ được tối đa
4 GB. exFAT nhận tệp có kích thước bất kỳ, còn thiết bị cũ thì không biết nó.

Với “Mã hóa bằng mật khẩu”, ai không biết mật khẩu thì không đọc được thẻ nhớ. OMG OS và Linux
mở được, Windows thì không. **Nếu bạn quên mật khẩu, các tệp sẽ mất.**

Việc xóa không gỡ bỏ các tệp cũ, chỉ gỡ thông tin cho biết chúng nằm ở đâu. Người có công cụ
thích hợp vẫn tìm ra được, trừ khi thẻ nhớ đã được mã hóa từ trước.

Trong cửa sổ dòng lệnh, [omg-sticks](../commands/omg-sticks.md) làm việc tương tự.
