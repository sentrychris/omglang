<!-- Translated from English page 413bdeec. -->

# Cái gì ở đâu

Các thư mục của hệ thống, các dịch vụ đang chạy, và nơi đọc những gì đã xảy ra.

- `/home`: mỗi người một thư mục
- `/bin`: các chương trình của hệ thống
- `/usr/share`: những gì chúng cần: phông chữ, hình ảnh, phần trợ giúp này
- `/opt`: các chương trình do người dùng cài đặt
- `/etc`: các cài đặt của máy tính: tên, người dùng, mạng
- `/var/log`: những gì các dịch vụ đã ghi lại
- `/media`: USB và thẻ nhớ
- `/tmp`: dùng tạm; trống sau mỗi lần khởi động
- `/proc`, `/dev`: không nằm trên đĩa: những gì hệ thống nói về chính nó, và các thiết bị

Một [bản cập nhật](../commands/omg-update.md) thay thế `/bin` và `/usr`. `/home`, `/etc`, `/opt` và `/var` giữ nguyên.

## Dịch vụ

Dịch vụ là chương trình làm việc không có cửa sổ, chẳng hạn dịch vụ âm thanh.
[service](../commands/service.md) liệt kê chúng:

    service
    service log sound
    admin service restart sound

Mỗi dịch vụ là một tệp nhỏ như `/usr/lib/services/sound.toml`. Dịch vụ của riêng bạn nằm trong
`/etc/services`:

    run = ["/home/ada/clock"]
    user = "ada"

Tệp trong `/etc` được ưu tiên hơn tệp trong `/usr`, theo từng dòng.

## Những gì đang diễn ra

- [Nhật ký](../programs/logs.md) hiện những gì các dịch vụ và nhân hệ thống đã viết, với dấu hiệu cho
  các lỗi
- [Giám sát hệ thống](../programs/monitor.md) hiện những gì đang chạy và mức sử dụng của chúng
- [ps](../commands/ps.md), [top](../commands/top.md), [free](../commands/free.md), [df](../commands/df.md) và [dmesg](../commands/dmesg.md) làm việc đó trong
  cửa sổ dòng lệnh
