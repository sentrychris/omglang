<!-- Translated from English page 4783ea64. -->

# Cài đặt

Màu sắc, kích thước, bàn phím, đồng hồ, âm thanh, mạng và người dùng đều ở trong một cửa sổ, tên là Cài đặt trong danh sách chương trình.

Những gì bạn thay đổi có hiệu lực ngay, và chỉ cho bạn. Mạng, giờ, tường lửa và danh sách người dùng thuộc về máy tính, nên ở đó chương trình hỏi mật
khẩu của bạn.

- **Mọi thứ đều quá nhỏ**: trang “Giao diện” phóng to lên, đến ba lần.
- **Khó nhìn, khó nghe hoặc khó nhấn**: trang “Trợ năng”. Xem
  [Nhìn, nghe và đôi tay](access.md).
- **Sai ngôn ngữ**: trang “Ngôn ngữ”. Màn hình nền đổi ngay, còn chương trình thì đổi khi được mở lần sau.
- **Sáng hoặc tối**, cùng với màu hay hình cho nền: cũng ở “Giao diện”.
- **Hiện ra chữ sai**: trang “Bàn phím” có danh sách 118 bàn phím. Xem
  [Ngôn ngữ và bàn phím](languages.md).
- **Đồng hồ sai vài giờ**: chọn nơi bạn ở trên trang “Ngày và giờ”. Nếu chính giờ bị sai, “Đặt ngày và giờ…” trên cùng trang đó sẽ
  chỉnh lại. Khi có mạng thì không cần: ở đó có các máy chủ cho biết mấy giờ.
- **Đặt tên khác cho máy tính**: trang “Máy tính này”. Người khác trên mạng tìm thấy nó bằng tên đó.
- **Làm việc ở đây từ một máy tính khác**: trang “Đăng nhập từ xa”.
- **Người khác cần đến được một chương trình ở đây**: trang “Tường lửa”. Xem [Mạng](network.md).
- **Bàn phím, chuột hoặc tai nghe không dây**: trang “Bluetooth” tìm và kết nối nó.
- **Không có mạng**: xem [Khi có gì đó không ổn](trouble.md).
- **Màn hình bị khóa** sau mười phút không nhấn phím, với người có mật khẩu. “Giao diện” chưa phải chỗ để đổi việc này: hãy viết `lock = 30` vào
  tệp dưới đây cho nửa giờ, hoặc `0` để không bao giờ khóa.

Tất cả nằm trong tệp `~/.config/omg/desktop.toml`, bạn cũng có thể sửa bằng trình soạn thảo. Một giây sau màn hình nền đã thấy thay đổi.
