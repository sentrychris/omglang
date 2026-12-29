<!-- Translated from English page a955b7d9. -->

# Cài đặt

Cách đưa OMG OS từ thẻ nhớ hoặc tệp ảnh lên một đĩa của máy tính.

OMG OS có thể dùng cả đĩa, khi đó **mọi thứ trên đĩa sẽ mất**. Hoặc nó dùng chỗ trống của một
đĩa có Windows hay Linux và giữ nguyên phần còn lại. Cả hai cách mới chỉ được thử trong máy ảo,
chưa bao giờ trên máy tính thật: hãy dùng một máy mà đĩa có mất cũng không sao, hoặc [sao chép
trước](files.md) mọi tệp.

1. Khởi động máy tính từ thẻ nhớ hoặc tệp ảnh.
2. Mở “Cài đặt OMG OS” trong danh sách chương trình, hoặc gõ `admin omg-install` trong cửa sổ
   dòng lệnh.
3. Chọn đĩa. Đĩa nào không dùng được thì có ghi lý do. Nếu còn đủ chỗ trống, hãy chọn có giữ
   lại mọi thứ trên đó hay không.
4. Đặt tên cho máy tính, và cho biết máy ở đâu.
5. Cho biết có mã hóa các tệp của bạn không. Khi đó ai lấy đĩa đi cũng không đọc được chúng, và
   máy tính hỏi mật khẩu mỗi lần khởi động. **Nếu bạn quên nó, các tệp sẽ mất.** Sau này không
   thay đổi được điều này.
6. Câu hỏi cuối cho xem một lần nữa đó là đĩa nào, cái gì sẽ mất và cái gì được giữ, và cho
   biết bạn phải gõ những từ nào. Trước đó không có gì được ghi.

Sau đó nó ghi, đọc lại tất cả và so sánh. Hãy rút thẻ nhớ ra và khởi động lại. Hệ thống mới hỏi
ai dùng nó.

Đĩa cần có chỗ cho hệ thống hai lần, vì [bản cập nhật](../commands/omg-update.md) nằm bên cạnh
hệ thống đang chạy, và thêm khoảng 150 MB. Máy tính có BIOS và có UEFI đều khởi động được nó,
nhưng không được khi Secure Boot đang bật: hãy tắt nó trong phần thiết lập của máy.

## Bên cạnh Windows hoặc Linux

Máy tính phải khởi động bằng UEFI, và trên đĩa phải có 1 GB trở lên không thuộc phân vùng nào.
Trước đó:

- **Sao chép các tệp của bạn** sang nơi khác. Một lỗi trong bảng phân vùng làm cho cả đĩa không
  đọc được
- **Tạo chỗ trống**: trong Windows, chương trình quản lý đĩa có thể thu nhỏ một phân vùng. Phần
  được giải phóng thì cứ để nguyên
- **Chuẩn bị sẵn khóa khôi phục** nếu Windows mã hóa đĩa của nó (BitLocker). Sau đó nó có thể
  hỏi đến
- **Tắt hẳn Windows**: giữ phím Shift trong khi bấm nút tắt. Nếu không, nó chỉ ngủ và các tệp
  của nó vẫn còn mở

Khi máy tính khởi động, OMG OS hiện các hệ thống khác trong năm giây, và một chữ số khởi động
một trong số đó. Màn hình nền cũng có thể khởi động lại vào chúng, ở chỗ tắt máy.
[omg-start](../commands/omg-start.md) thay đổi thứ tự.

## Hệ thống đã cài không khởi động được nữa

Khởi động từ thẻ nhớ, mở “Cài đặt OMG OS”, chọn đĩa và “Sửa hệ thống trên đó”. Cách này đặt hệ
thống của thẻ nhớ bên cạnh hệ thống trên đĩa. Mọi thứ trong `/home` và `/etc` đều được giữ.
Phiên bản mới hơn trên thẻ nhớ cũng vào đĩa theo cách đó.

Nếu cửa sổ lại nói rằng các tệp của nó bị hỏng thì không sửa được, và “Tiếp tục” sẽ xóa đĩa. Nó
vẫn khởi động được chứ? Vậy trước hết hãy tạo [bản sao lưu](../programs/backup.md) trong đó vào
một thẻ nhớ khác: nó cho biết những tệp nào không lưu được. Sau đó cài lại OMG OS và lấy lại
các tệp của bạn từ bản sao lưu.

[omg-install](../commands/omg-install.md) cho biết có thể làm gì trong cửa sổ dòng lệnh.
