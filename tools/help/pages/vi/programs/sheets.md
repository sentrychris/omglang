<!-- Translated from English page b4959e02. -->

# Bảng tính

Dành cho những bảng biết tự tính toán: ngân sách, điểm số, giờ làm việc, chi phí của một chuyến đi.

Chương trình mở và lưu các tệp của Microsoft Excel từ 2007 (`.xlsx`) và của LibreOffice (`.ods`), cùng
những bảng ở dạng văn bản thuần (`.csv`). “Lưu thành PDF…” trong menu “Tệp” tạo ra những trang trông
giống nhau trên mọi máy tính.

## Công thức

Những gì bắt đầu bằng `=` là công thức. Ô hiện kết quả của công thức, và tính lại khi một ô mà công
thức dùng đến thay đổi.

- `=B2*C2`: giá trị trong `B2` nhân với giá trị trong `C2`
- `=SUM(B2:B9)`: tổng của mọi số từ `B2` đến `B9`. `Alt+=` viết sẵn công thức này cho bạn
- `=IF(D2>100, "much", "little")`: một trong hai thứ
- `=Prices!B2`: một ô của trang tính “Prices”

Bạn không cần gõ tên ô: hãy nhấp vào các ô trong khi viết công thức, hoặc kéo qua nhiều ô. Khi bạn gõ
những chữ đầu của một hàm, một danh sách hiện các hàm phù hợp. “Hàm…” trong menu “Chèn” có đủ mọi hàm
và tìm được theo việc mà hàm làm. Tên hàm là tên tiếng Anh trong mọi ngôn ngữ.

Ở những nơi viết `1,5` cho một rưỡi, như ở Việt Nam, giữa các phần của một hàm là dấu `;`:
`=ROUND(B2; 2)`.

Công thức được sao chép sang chỗ khác thì dùng những ô khác ở đó: xuống một hàng thì nó lấy các ô thấp
hơn một hàng. Dấu `$` giữ cho ô không đổi: `$B$1` ở đâu cũng là `B1`. `F4` đặt dấu đó cho bạn.

Những gì một ô hiện ra khi không tính được:

- `#DIV/0!`: có phép chia cho số không
- `#NAME?`: không có hàm hoặc tên nào như vậy
- `#REF!`: ô được dùng đến đã bị xóa
- `#VALUE!`: có văn bản ở chỗ cần một số
- `#N/A`: không tìm thấy giá trị cần tìm
- `#SPILL!`: kết quả cần nhiều ô, mà một trong số đó không trống

## Phím

- `Enter`, `Tab`: ghi lại rồi đi tiếp, xuống dưới hoặc sang bên; thêm `Shift` thì theo chiều ngược lại
- `F2`: sửa nội dung của ô; `Escape` để nguyên như cũ
- `Alt+Enter`: dòng mới trong ô
- `Ctrl+Enter`: ghi cùng một nội dung vào mọi ô đã chọn
- `Ctrl` và một phím mũi tên: đến cuối bảng; thêm `Shift` thì chọn mọi thứ từ đây đến đó
- `Ctrl+Space`, `Shift+Space`: cả cột, cả hàng; `Ctrl+A` cả bảng
- `Ctrl+D`, `Ctrl+R`: sao chép ô đầu tiên xuống dưới, hoặc sang bên
- `Ctrl+Shift+V`: chỉ dán giá trị
- `Ctrl+Z`, `Ctrl+Y`: hoàn tác việc bạn vừa làm, và làm lại
- `Ctrl+F`, `F3`: tìm, và tìm chỗ tiếp theo; `Ctrl+H` thay thế
- `Ctrl+G`: đến một ô, chẳng hạn `C200`
- `Ctrl+Page Down`, `Ctrl+Page Up`: trang tính sau, trang tính trước
- `Ctrl+1`: mọi thứ về định dạng của ô
- `Ctrl+B`, `Ctrl+I`, `Ctrl+U`: đậm, nghiêng, gạch chân
- `Ctrl++`, `Ctrl+-`: chèn ô, xóa ô
- `Ctrl+;`: ngày hôm nay
- `F6`: từ bảng đến các công cụ, thanh công thức và các trang tính, rồi quay lại

## Dùng chuột

Kéo qua các ô để chọn chúng. Tổng của chúng hiện ở cuối cửa sổ. Kéo ô vuông nhỏ ở góc của vùng đã chọn
để điền tiếp: `1` và `2` thành 3, 4, 5, công thức được sao chép, ngày tháng tăng thêm từng ngày. Kéo mép
của vùng đã chọn để chuyển nó đi.

Kéo đường giữa hai chữ cái ở phía trên để làm một cột rộng hơn. Nhấp hai lần vào đó thì cột rộng vừa đủ.

## Sắp xếp và bộ lọc

Menu “Dữ liệu” sắp xếp bảng theo cột mà bạn đang ở, hoặc theo nhiều nhất ba cột bằng “Sắp xếp…”.
“Bộ lọc” đặt một nút ở mỗi cột. Danh sách của nút đó cho biết những hàng nào được hiện, còn các hàng khác
chỉ bị ẩn đi: “Hiện mọi hàng” đưa chúng trở lại. Ở hàng đầu tiên, `Alt+Down` mở danh sách đó. Ở các ô
khác, nó đưa ra những văn bản đã có trong cột để bạn chọn.

“Cố định hàng và cột” trong menu “Xem” giữ yên những gì ở phía trên và bên cạnh ô mà bạn đang ở, nhờ đó
tên các cột vẫn còn khi bạn đi xuống.

## Định dạng có điều kiện

Ô có thể đổi màu theo nội dung của nó: chẳng hạn màu đỏ cho mọi giá trị nhỏ hơn không, hoặc màu xanh lá
cho mười giá trị lớn nhất. Hãy chọn các ô, rồi chọn “Mới…” trong mục “Định dạng có điều kiện” của menu
“Định dạng”. Ở đó bạn cho biết khi nào thì áp dụng, và khi ấy các ô trông ra sao. Khi một giá trị thay
đổi, màu của ô cũng đổi theo. Trong mục đó còn có:

- “Tô màu từ nhỏ đến lớn”: giá trị nhỏ có một màu, giá trị lớn có màu khác, còn lại là màu ở giữa
- “Thanh dài ngắn theo giá trị”: mỗi ô có một thanh
- “Hình nhỏ”: mũi tên, đèn giao thông hoặc lá cờ cho biết giá trị lớn đến đâu

Nếu dùng công thức, định dạng có thể phụ thuộc vào một ô khác. Với các ô từ `A2` đến `D9`, `=$C2>100`
tô màu cả hàng khi ô của hàng đó ở cột `C` lớn hơn 100. Công thức được viết cho ô đầu tiên, còn các ô
khác dùng những ô bên cạnh chúng, giống như khi sao chép công thức.

“Tất cả trên trang tính này…” liệt kê mọi định dạng như vậy để bạn sửa hoặc xóa bỏ. Khi hai định
dạng cùng áp dụng cho một ô, định dạng ở trên được ưu tiên; “Chuyển lên” và “Chuyển xuống” đổi thứ
tự của chúng.

## In

“Trang…” trong menu “Tệp” có khổ giấy, những gì ở đầu và cuối mỗi trang, và các hàng lặp lại trên mỗi
trang. “Vừa với số trang” ở đó thu nhỏ một bảng rộng cho vừa một trang. Cũng có thể [in](print.md) một
phần của trang tính: trước hết hãy chọn các ô, rồi chọn “Chỉ các ô đã chọn”.

## Tệp của chương trình khác

Các chương trình khác làm được những điều mà chương trình này không làm được, chẳng hạn biểu đồ. Khi một
tệp có những thứ đó, một dòng phía trên bảng nêu tên chúng. Chúng vẫn còn trong tệp cho đến khi bạn lưu.

Khi có gì sắp mất, cửa sổ nêu tên nó trước khi lưu. Khi đó hãy lưu với tên khác, và tệp đầu tiên vẫn giữ
nguyên. Tệp `.csv` chỉ giữ một trang tính và chỉ những gì các ô hiện ra, không có công thức và màu sắc.

Khi một tệp `.csv` trông không đúng, hãy chọn “Cách ghi tệp…” trong menu “Tệp”. Ở đó bạn cho biết dấu nào
ngăn cách các cột, và tệp dùng bảng mã nào.

## An toàn khi mở

Một bảng có thể đến từ bất kỳ ai. Macro trong đó không bao giờ được chạy, công thức không thể khởi động
chương trình hay lấy gì từ internet, và công thức trong tệp `.csv` vẫn chỉ là văn bản. Một liên kết chỉ
mở sau một câu hỏi có hiện địa chỉ của nó.

## Sau khi bị dừng đột ngột

Những gì bạn chưa lưu được giữ lại vài giây một lần. Nếu chương trình hoặc máy tính dừng, bảng lại có ở
đó vào lần tới bạn mở bảng tính. Hãy lưu nó khi đó nếu bạn muốn giữ.

## Những gì chưa làm được

Chương trình không vẽ biểu đồ, không hiện hình ảnh, và không có bảng tổng hợp (pivot). Chương trình cũng
không biết đến các quy tắc về những gì được nhập vào ô. Không mở được bảng từ trước năm 2007 (`.xls`) và
bảng có mật khẩu.
