<!-- Translated from English page fcaf536f. -->

# Trình soạn thảo văn bản

Dành cho thư từ, ghi chú, và cho các chương trình.

Nó không bao giờ hỏi có lưu hay không khi bạn đóng cửa sổ: văn bản chưa lưu sẽ lại có ở đó
lần sau, với một dấu chấm trước tên, kể cả sau khi máy gặp sự cố. Bản thân tệp chỉ thay đổi
khi bạn lưu bằng `Ctrl+S`.

## Phím

- `Ctrl+N`, `Ctrl+O`, `Ctrl+S`: văn bản mới, mở văn bản, lưu nó
- `Ctrl+Shift+S`: lưu với tên khác
- `Ctrl+P`: [in](print.md) văn bản, dù đã lưu hay chưa
- `Ctrl+W`: đóng văn bản này; `Ctrl+Page Up`, `Ctrl+Page Down` chuyển sang văn bản khác
- `Ctrl+F`, `F3`: tìm, và tìm chỗ tiếp theo; `Ctrl+H` thay thế
- `Ctrl+G`: đến một dòng
- `Tab`, `Shift+Tab`: đẩy các dòng đã chọn sang phải, sang trái
- `Ctrl+D`: thêm một dòng giống vậy; `Ctrl+Shift+K` xóa dòng
- `Alt+Up`, `Alt+Down`: di chuyển dòng
- `Ctrl++`, `Ctrl+-`: to hơn, nhỏ hơn

## Cho các chương trình

- `F5`: chạy; `Ctrl+F5` với các từ sau tên; `Shift+F5` dừng
- `F6`: dựng chương trình
- `F7`: kiểm tra, và `F8` đến lỗi tiếp theo; khi lưu cũng kiểm tra
- `Ctrl+Shift+I`: sắp xếp lại cho gọn
- `Ctrl+/`: biến các dòng thành chú thích, hoặc ngược lại
- `Ctrl+B`: đến dấu ngoặc còn lại

Thứ bạn tìm là một mẫu: `.` là một chữ bất kỳ, `[0-9]+` là một số, và `\.` là một dấu chấm.

## Tập tin từ máy tính cũ

Một chương trình cũ có thể ghi bằng bảng mã khác UTF-8, chẳng hạn Windows-1251. Trình soạn
thảo tự tìm ra đó là bảng mã nào, hiện nó ở dưới cùng và lưu tập tin lại như vậy. Nếu chữ bị
sai, hãy chọn “Bảng mã” trong trình đơn “Tệp”, rồi chọn bảng mã mà chữ hiển thị đúng.
