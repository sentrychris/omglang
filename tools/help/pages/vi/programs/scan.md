<!-- Translated from English page 72336665. -->

# Quét

Quét các trang bằng máy quét trên mạng của bạn hoặc trên USB, và lưu thành PDF hoặc hình ảnh.

1. Đặt một trang lên mặt kính, hoặc một xấp vào khay nạp giấy
2. Nhấp “Quét”, hoặc nhấn `Enter`
3. Làm lại như vậy cho các trang khác
4. Nhấp “Lưu…”, hoặc nhấn `Ctrl+S`

- “Máy quét”: máy quét được tìm thấy sẽ tự vào danh sách
- “Từ”: mặt kính hoặc khay nạp giấy. Ngay khi có giấy trong khay, khay được chọn, trừ khi bạn đã chọn thứ khác
- “Độ phân giải”: độ mịn. 300 dpi là tốt cho thư từ, 600 cho ảnh chụp. Nhiều hơn sẽ làm tệp lớn hơn nhiều
- “Giấy”: trang lớn bao nhiêu. “Toàn bộ” là tất cả những gì máy quét với tới

## Các trang

Các nút dưới một trang dùng để xoay trang, chuyển nó đến chỗ khác giữa các trang, hoặc bỏ nó đi.

- `Page Up`, `Page Down`: các trang, khi trang đang nhận bàn phím
- `Ctrl+L`, `Ctrl+R`: xoay trang sang trái hoặc sang phải
- `Delete`: bỏ trang

Trong PDF tất cả các trang nằm trong một tệp. Với JPEG hoặc PNG mỗi trang thành một hình ảnh, và nếu có nhiều thì chúng
được đánh số. Bạn chọn điều đó ở chỗ ghi tên.

`Escape` dừng máy quét. Khi máy không quét, phím này đóng cửa sổ, và hỏi trước nếu có những trang bạn chưa lưu.

## Chữ trên trang

“Có thể tìm chữ” được đánh dấu. Chữ trên mỗi trang được đọc sau khi quét xong và được lưu trong
tệp PDF, ở chỗ không ai nhìn thấy. Nhờ vậy sau này bạn có thể tìm lá thư theo nội dung của nó,
sao chép từ đó và nghe đọc thành tiếng. Trang nằm ngược trong máy quét sẽ được xoay lại.

Việc này diễn ra trên máy tính của bạn. Không có gì được gửi đi đâu. Chữ viết tay không đọc
được, và trong hình JPEG và PNG không có chỗ cho chữ.

## Bản sao

“In…” hoặc `Ctrl+P` chuyển các trang sang cửa sổ [in](print.md). Ở đó bạn chọn máy in và số bản. Những trang đã quét
hai mặt được in hai mặt, nếu máy in làm được. Không cần lưu các trang để làm việc đó.

## Máy quét yêu cầu mật khẩu

Khi đó một hộp thoại sẽ hỏi mật khẩu. Nhiều máy quét chỉ cần mật khẩu, không cần tên. Cửa sổ quên mật khẩu khi bạn đóng
nó, và mật khẩu không được ghi lại ở đâu cả. Nếu hộp thoại nói rằng người khác có thể đọc được mật khẩu, thì máy quét
không mã hóa những gì được gửi đến nó. Khi đó hãy dùng một mật khẩu không mở được thứ gì khác.

Nếu cửa sổ hỏi một máy quét có còn là máy cũ không, thì máy đó đưa ra chứng chỉ khác với trước đây. Điều đó là đúng nếu
máy đã được cài đặt lại. Nếu không ai làm việc đó, hãy hỏi người phụ trách mạng.

## Khi không tìm thấy máy quét

Chương trình dùng được với những máy quét có ghi “AirPrint” hoặc “Mopria” trên hộp, như nhiều máy in có máy quét. Những
máy cần trình điều khiển riêng thì không dùng được.

- Máy đã bật chưa, và có ở cùng mạng với máy tính này không?
- “Thêm máy quét…” nhận địa chỉ của máy. Máy quét hiện địa chỉ trong menu của nó, thường ở mục “Mạng”
- Với cáp USB có thể mất vài giây trước khi máy xuất hiện

Trong cửa sổ dòng lệnh có các lệnh [scan](../commands/scan.md) và
[scanners](../commands/scanners.md). [ocr](../commands/ocr.md) đọc những hình bạn đã có.
