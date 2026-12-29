<!-- Translated from English page 13d86247. -->

# Hẹn giờ thực hiện công việc một lần hoặc định kỳ

Máy tính có thể làm việc gì đó cho bạn vào giờ bạn chọn, một lần hoặc lặp đi lặp lại, cả khi bạn không đăng nhập. Muốn vậy máy
phải đang bật.

## Một lần

[at](../commands/at.md) nhận các lệnh và chạy chúng sau. Gõ phần này trong
[cửa sổ dòng lệnh](terminal.md), và kết thúc danh sách lệnh bằng `Ctrl+D`:

    at 5pm
    cp -r ~/documents ~/copy

`atq` cho thấy những gì đang chờ, và `atrm` bỏ nó đi.

## Lặp đi lặp lại

[crontab](../commands/crontab.md) giữ một bảng có một dòng cho mỗi công việc. Lệnh này mở bảng trong
trình soạn thảo:

    crontab -e

Mỗi dòng bắt đầu bằng phút, giờ, ngày, tháng và thứ trong tuần, còn `*` nghĩa là “luôn luôn”. Tiếp theo là
lệnh:

    30 9 * * mon-fri  sh ~/bin/report.sh
    @daily            sh ~/bin/tidy.sh

Lệnh thứ nhất chạy vào các ngày làm việc lúc chín giờ rưỡi, và chỉ khi máy tính đang bật lúc đó hoặc muộn nhất ba giờ sau. Lệnh
thứ hai chạy mỗi ngày một lần, và được làm bù nếu máy tính đã tắt.

`crontab --next` cho biết lần tới mỗi lệnh bắt đầu khi nào, nhờ đó bạn thấy một dòng có đúng ý bạn
hay không.

## Kết quả ra sao

Không có gì hiện trên màn hình. Những gì các lệnh viết ra nằm trong một tệp mang tên bạn:

    less /var/log/cron/ada.log

Nếu một việc chạy được trong cửa sổ dòng lệnh mà không chạy đúng giờ, có thể đó là chương trình không nằm trong `/bin`, `/usr/bin`,
`/opt/bin` hay `~/.local/bin`: hãy viết đường dẫn đầy đủ của nó vào bảng.

## Khi đổi giờ

Giờ ở đây là giờ của đồng hồ trên màn hình của bạn. Công việc lúc hai giờ rưỡi sẽ chạy lúc ba giờ vào đêm mà giờ đó bị bỏ qua, và
chỉ một lần vào đêm mà giờ đó đến hai lần.
