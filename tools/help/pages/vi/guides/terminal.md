<!-- Translated from English page 98553190. -->

# Cửa sổ dòng lệnh

Một cửa sổ để bạn gõ lệnh, và máy tính trả lời bằng chữ.

Mở “Cửa sổ dòng lệnh” từ danh sách chương trình. Dòng đang chờ bạn kết thúc bằng `$`. Gõ
dòng này rồi nhấn `Enter`:

    ls

Đó là tên các tệp của bạn. Lệnh là một từ, và phần đứng sau nói rõ thêm: `ls -l Pictures`
liệt kê thư mục Pictures kèm kích thước và ngày tháng.

## Mười lệnh đầu tiên

- [ls](../commands/ls.md): trong thư mục có gì
- [cd](../commands/sh.md): vào một thư mục: `cd Pictures`, `cd ..` để ra ngoài, `cd` để về
  thư mục của bạn
- [pwd](../commands/pwd.md): bạn đang ở đâu
- [cat](../commands/cat.md), [less](../commands/less.md): hiện một văn bản; trong less, `q`
  để thoát
- [cp](../commands/cp.md), [mv](../commands/mv.md), [rm](../commands/rm.md): sao chép, di
  chuyển, xóa; ở đây không có thùng rác
- [mkdir](../commands/mkdir.md): tạo thư mục
- [grep](../commands/grep.md): các dòng có chứa một từ
- [nano](../commands/nano.md): sửa văn bản ngay tại đây; cũng có [vi](../commands/vi.md)
- [man](../commands/man.md): trang nói về một lệnh: `man cp`

## Gõ ít hơn

- `Tab` điền nốt tên, nhấn hai lần thì hiện những gì có thể
- `Up` gọi lại lệnh trước, `Ctrl+R` tìm lệnh cũ hơn
- `!!` thay cho lệnh cuối cùng: `admin !!` chạy lại lệnh đó với quyền quản trị
- `*` thay cho chữ bất kỳ: `ls *.jpg`
- Có thể kéo tệp từ chương trình Tệp vào cửa sổ dòng lệnh

Tên có dấu cách cần dấu ngoặc kép: `cat "my letter.txt"`.

## Dừng một việc

- `Ctrl+C` kết thúc chương trình đang chạy
- `Ctrl+Z` tạm dừng nó; `fg` cho chạy tiếp, `bg` cũng vậy nhưng chạy nền
- `Ctrl+D` trên dòng trống để thoát

## Ghép các lệnh

Những gì một lệnh viết ra, lệnh sau đọc được nếu có `|` ở giữa. Năm tệp lớn nhất của một thư
mục:

    du -a Pictures | sort -n -r | head -n 5

Còn `>` ghi kết quả vào tệp:

    ls -l > list.txt

Khi đó những gì có trong `list.txt` sẽ mất; `>>` ghi vào cuối.

## Lệnh của riêng bạn

Viết các dòng này vào một tệp, ví dụ `hello`:

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

rồi biến nó thành chương trình:

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md) trình bày ngắn gọn toàn bộ ngôn ngữ này.
