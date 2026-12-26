<!-- Translated from English page 87373059. -->

# Người dùng và mật khẩu

Nhiều người có thể dùng chung máy tính, mỗi người có tệp, cài đặt và chương trình riêng.

Người đầu tiên được thêm khi hệ thống khởi động lần đầu. Người đó được phép thay đổi hệ
thống. Những người khác được thêm ở trang “Người dùng” trong
[cài đặt](../programs/settings.md), và ở đó cũng chọn ai nữa được phép làm việc này.

- Không ai đọc được tệp của người khác, trừ khi họ cho phép: xem
  [chmod](../commands/chmod.md).
- Mật khẩu của bạn được đổi ở cùng trang đó, hoặc bằng [passwd](../commands/passwd.md).
- Máy tính chỉ có một người và người đó không có mật khẩu thì khởi động mà không hỏi.
- Phím logo và `L` khóa màn hình. Sau mười phút, màn hình tự khóa nếu bạn có mật khẩu.

## Cho toàn hệ thống

Cài đặt hệ thống, các dịch vụ và tệp của người khác cần nhiều quyền hơn công việc hằng ngày.
Khi đó chương trình hỏi mật khẩu **của bạn**, và mật khẩu chỉ có hiệu lực cho một lần đó.
Trong cửa sổ dòng lệnh, lệnh [admin](../commands/admin.md) làm việc này:

    admin service restart sound

Chỉ gõ mật khẩu nếu chính bạn vừa yêu cầu một việc cần đến nó.

## Quên mật khẩu

Người được phép thay đổi hệ thống có thể đặt mật khẩu mới cho bạn ở trang “Người dùng”. Nếu
không còn ai khác, chỉ có thể đọc các tệp trên đĩa từ một hệ thống khác: từ màn hình đăng
nhập không có cách nào vượt qua mật khẩu.
