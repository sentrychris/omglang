<!-- Translated from English page 4c6983a3. -->

# Thư mục mạng

Mở thư mục của các máy tính khác: của Windows, của NAS, và của các máy tính có SSH.

Cửa sổ liệt kê các máy tính trên mạng của bạn có thư mục cho người khác. Nhấp hai lần vào một máy để hiện các thư mục của
nó, và nhấp hai lần vào một thư mục để mở. Khi đó [trình quản lý tệp](files.md) hiện nó, và mọi chương trình đều có thể mở và
lưu tệp ở đó. Trong trình quản lý tệp nó nằm ở bên trái, và “Thư mục mạng…” trong menu “Đi” của trình đó mở cửa sổ này.

- Máy tính không có trong danh sách có thể mở bằng địa chỉ, như `smb://nas/photos` hoặc `sftp://ada@nas/srv/music`
- Lần đầu tiên, máy tính có SSH hiện khóa của nó. Hãy so với khóa mà chính máy tính đó hiện ra. Bạn chỉ bị hỏi một lần
- “Với tư cách khách”: không cần tên, ở nơi máy tính kia cho phép
- “Xóa khỏi danh sách”: quên một địa chỉ mà bạn đã mở trước đây

Mật khẩu của bạn không được lưu ở đâu cả: khi cửa sổ này đã đóng, nó được hỏi lại cho thư mục tiếp theo. Khi bạn đăng xuất,
tất cả các thư mục được đóng.

## Khi có gì đó không hoạt động

- **Không tìm thấy ai**: nhiều máy tính không báo rằng chúng có mặt. Hãy thử địa chỉ
- **Tên hoặc mật khẩu không đúng**: quan trọng là tên của bạn trên máy tính kia. Với Windows đó thường là địa chỉ email của tài
  khoản bạn ở đó
- **Máy chỉ biết SMB 1 cũ**: cách đó không an toàn, và không được cung cấp ở đây. Thường có thể chọn bản mới hơn trong cài đặt của
  máy tính kia
- **Máy không còn trả lời**: các chương trình nhận lỗi sau vài giây. Thư mục lại hoạt động khi máy tính trở lại

Từ đây chưa thể chia sẻ thư mục. Với SSH các máy tính khác có thể đến thư mục của bạn: xem [sshd](../commands/sshd.md). Trong
dòng lệnh có [omg-folder](../commands/omg-folder.md).
