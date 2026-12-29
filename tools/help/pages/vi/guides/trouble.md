<!-- Translated from English page db183d46. -->

# Khi có gì đó không ổn

Nên thử gì, và xem ở đâu.

## Một chương trình không trả lời

Sau năm giây, cửa sổ của nó nhạt đi, và một thông báo hỏi có kết thúc nó không. Nút của nó trên thanh có “Kết thúc chương trình” trong menu của nút
phải. [Giám sát hệ thống](../programs/monitor.md) có thể kết thúc mọi thứ của bạn, và [kill](../commands/kill.md) trong cửa sổ dòng lệnh cũng vậy.
Những gì chưa lưu trong đó sẽ mất; nhưng trình soạn thảo văn bản vẫn giữ văn bản của bạn.

## Màn hình nền không trả lời

`Ctrl+Alt+Backspace` kết thúc nó cùng mọi chương trình trong đó, và đưa về màn hình đăng nhập.

## Máy tính không khởi động sau khi cập nhật

Hãy khởi động lại lần nữa: sau một lần thử không thành công, hệ thống trước khi cập nhật tự trở lại. Để tự chọn, hãy giữ phím cách trong khi máy tính khởi động. Nếu cả hai đều không khởi động được, [một USB sẽ sửa đĩa](install.md).

## Đĩa đã đầy

Dọn sạch thùng rác, và xem bằng [Dung lượng đĩa](../programs/space.md) cái gì lớn. Khi không còn chỗ trống, các chương trình không lưu được.

## Bộ nhớ đã đầy

Các chương trình và những gì đang mở trong đó cần bộ nhớ. Khi còn ít, một thông báo cho biết điều đó và nêu tên chương trình
chiếm nhiều nhất: hãy đóng nó, hoặc đóng bớt những gì đang mở trong đó. Khi không còn chút nào, hệ thống kết thúc chương trình
chiếm nhiều nhất, và một thông báo cho biết đó là chương trình nào. [Giám sát hệ thống](../programs/monitor.md) cho thấy mỗi
chương trình chiếm bao nhiêu.

## Không có mạng

Trang “Mạng” trong cài đặt nói những gì máy tính biết. Trong cửa sổ dòng lệnh:

    cat /proc/net/status

- `card none`: không có cạc mạng, hoặc OMG OS không biết cạc đó.
- `link down`: hãy xem lại dây cáp.
- Wi-Fi: [omg-wifi](../commands/omg-wifi.md) cho biết tình trạng và lần gần nhất đã hỏng ở đâu.
- `state asking`: bộ định tuyến chưa cấp địa chỉ. Nó có đang bật không?
- `state taken`: một máy tính khác đang có địa chỉ được gõ bằng tay.
- Một trang không mở được bằng tên, nhưng các trang khác thì được: do máy chủ, không phải do mạng của bạn.
- Người khác không đến được một chương trình ở đây: nó cần một quy tắc, xem [Mạng](network.md).

## Thiết bị Bluetooth không kết nối được

Giữ nút Bluetooth của nó, hoặc nút bật, cho đến khi đèn nhấp nháy: chỉ khi đó người khác mới tìm
thấy nó. Sau đó nhấn “Tìm thiết bị” ở trang “Bluetooth” trong phần cài đặt. Trang đó cũng cho biết
khi bộ điều hợp của máy tính không hoạt động, và vì sao. Nếu từ đó thiết bị đã kết nối với một máy
tính khác, hãy chọn “Quên…” rồi kết nối lại từ đầu. Mật khẩu của ổ đĩa đã mã hóa được hỏi trước
khi có Bluetooth: khi đó cần bàn phím của máy tính, hoặc một bàn phím có dây.
Tai nghe đang kết nối với điện thoại thường không trả lời ai khác: hãy ngắt kết nối ở đó trước.

## Không có âm thanh

Có phải đang tắt tiếng không? Trên thanh có ký hiệu hình loa, trong đó có thanh trượt cho từng chương trình. Nếu không có ký hiệu, thì không tìm thấy cạc
âm thanh, hoặc dịch vụ đã kết thúc: `service log sound` nói vì sao, và `admin service restart sound` khởi động lại dịch vụ.

## Người khác không nghe thấy tôi

Bấm “Dùng thử micrô” trên trang “Âm thanh” trong cài đặt rồi nói: vạch bên cạnh phải chuyển động. Nếu nó hầu như không chuyển
động, hãy kéo thanh trượt phía trên sang phải. Nếu có nhiều micrô, hãy chọn đúng cái. Một số tai nghe có công tắc riêng. Chừng
nào một chương trình còn đang nghe, trên thanh ở cạnh màn hình có một micrô màu đỏ, và bấm vào đó sẽ cho biết là chương trình
nào.

## Chữ sai

Chọn bàn phím của bạn trên trang “Bàn phím” trong cài đặt. Với bàn phím có hai bảng chữ cái, ký hiệu trên thanh cho biết bảng nào đang bật.

## Một lệnh nói “Permission denied”

Tệp đó là của người khác. `ls -l` cho biết của ai. Với các tệp của chính hệ thống thì có [admin](../commands/admin.md).

## Cần có người xem giúp

Những thứ này nói lên nhiều nhất với người hiểu hệ thống:

    uname -a
    dmesg > kernel.txt
    service > services.txt

Có thể gửi chúng dưới dạng tệp. Hãy đọc trước: trong đó có thể có tên các tệp và chương trình của bạn.
