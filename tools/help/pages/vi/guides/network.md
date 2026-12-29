<!-- Translated from English page 1267be56. -->

# Mạng

Máy tính vào mạng như thế nào, và ai được kết nối đến nó.

Với dây cáp nối đến bộ định tuyến thì không phải làm gì: bộ định tuyến cấp địa chỉ cho máy tính. Không có cáp thì có Wi-Fi, với các card và bộ
chuyển đổi mà OMG OS biết.

- Trang “Mạng” trong [cài đặt](../programs/settings.md) cho biết máy tính được kết nối ra sao. Ở đó bạn cũng tự đặt địa chỉ cho máy, nếu có ai bảo
  bạn làm vậy.
- [Trình duyệt web](../programs/browser.md) mở các trang.
- Khi không hoạt động, xem [Khi có gì đó không ổn](trouble.md).

## Mạng không dây

Với card hoặc bộ chuyển đổi Wi-Fi mà OMG OS biết, trên thanh có một biểu tượng. Nhấp vào đó sẽ hiện các mạng có ở đây; chọn mạng của bạn, gõ mật khẩu, và từ
đó máy tính tự kết nối. “Quên” làm máy quên mạng và mật khẩu. Trang “Mạng” trong cài đặt có cùng danh sách, còn trong cửa sổ dòng lệnh đó là
[omg-wifi](../commands/omg-wifi.md).

- Đến nay máy tính biết hai loại: Intel Wireless-AC 9461, 9462 và 9560, AX101, AX201 và AX211 trong máy xách tay có bộ xử lý Intel từ thế hệ 10 đến 14 cùng
  AX200 và AX210 trong mọi máy tính, và các bộ chuyển đổi USB có chip
  MT7601U. **Một chiếc 9461 thật cho đến nay đã vào được một mạng**, điểm phát sóng của điện thoại; chưa ai thử bộ chuyển đổi USB. Hãy cho chúng tôi biết với
  chiếc của bạn thì thế nào.
- Cả hai đều cần một tệp của nhà sản xuất. OMG OS có sẵn tệp đó, nên không phải làm gì.
- WPA2 và WPA3 có mật khẩu đều hoạt động, mạng không có mật khẩu cũng vậy. Mạng của công ty, nơi mỗi người có tên và mật khẩu riêng, thì chưa, còn WEP sẽ không
  bao giờ: nó không bảo vệ được gì.
- Khi máy tính cũng cắm cáp, cáp sẽ được dùng.

**Mật khẩu đúng mà máy tính không vào được.** Đánh dấu “Hiện mật khẩu” và xem lại. “Bàn phím” ở bên cạnh cho biết máy tính nghĩ bạn có những phím nào: trên bàn
phím khác, `@`, `"` và `#` nằm ở chỗ khác. Một số mạng, trong chung cư và khách sạn, chỉ cho những thiết bị chúng biết vào. Trang “Mạng” trong cài đặt hiện địa chỉ
MAC để bạn nhập ở đó, trong ứng dụng hoặc trên trang của họ.

## Ai được kết nối đến

Các máy tính khác không thể bắt đầu gì với máy này: tất cả đều bị từ chối, và chỉ ping từ cùng mạng mới được trả lời. Điều đó không ảnh hưởng đến những gì chính bạn
bắt đầu, chẳng hạn mở một trang.

Chương trình mà người khác cần đến được phải có một quy tắc. Chương trình này, `hello.omg`, trả lời mọi trình duyệt web bằng một dòng:

    ;;;omg
    alloc door := tcp_listen("0.0.0.0", 8000)
    loop true {
        alloc caller := tcp_accept(door)
        tcp_write(caller, string_bytes("HTTP/1.0 200 OK\r\n\r\nHello\n"))
        tcp_close(caller)
    }

Chạy nó bằng `omg hello.omg`. Trang “Tường lửa” trong cài đặt có nút “Thêm…”: chọn “Cổng khác” và gõ 8000. Trong cửa sổ dòng lệnh thứ hai thì đó là

    admin firewall allow tcp 8000 from network

Các máy tính khác trong nhà giờ tìm thấy nó tại `http://ADDRESS:8000`, với địa chỉ mà trang “Mạng” trong cài đặt hiện ra.

Trang đó liệt kê các quy tắc, và bên dưới là ai đã muốn đến một chương trình ở đây mà bị từ chối; lệnh là [firewall](../commands/firewall.md).
`admin firewall remove 1` bỏ quy tắc đầu tiên.

Để đăng nhập vào máy tính này từ một máy khác, hoặc để sao chép tệp, hãy bật “Người khác có thể đăng nhập vào đây” trên trang “Đăng nhập từ xa” trong cài đặt. Việc đó cũng
mở tường lửa cho nó, và cho biết phải gõ gì trên máy kia. Xem thêm [sshd](../commands/sshd.md).
