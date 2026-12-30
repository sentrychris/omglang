<!-- Translated from English page 7a98ea17. -->

# Viết chương trình

Ngôn ngữ của hệ thống này có tên là OMG, và mọi thứ cần để làm việc với nó đã được cài đặt.

Viết đoạn này bằng [trình soạn thảo văn bản](../programs/edit.md) vào tệp `hello.omg`:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` chạy nó, và cửa sổ dòng lệnh cũng vậy:

    omg hello.omg

`omg --build hello.omg hello` biến nó thành một chương trình tự chạy được.

## Ngôn ngữ trong một phút

- `alloc x := 1` tạo một biến, `x := 2` thay đổi nó
- `emit x` viết một dòng
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` là một danh sách, `{name: "Ada", age: 36}` là một từ điển: `d.name`
- `f"{name} is {age}"` đặt các giá trị vào văn bản
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` một trong hai
- `try { } except e { }`, và `raise ValueError("no")`
- `# ...` dành cho người đọc

Có thể viết kiểu, và khi đó chúng có hiệu lực: `proc add(a: Int, b: Int): Int`.

## Mô-đun

    import "std/str" as str
    emit str.split("a,b,c", ",")

Trong `/bin/std` có các mô-đun cho văn bản, danh sách, tệp, đường dẫn, các chương trình khác, số, JSON, TOML, CSV, biểu thức chính
quy, kiểm thử và nhiều thứ khác. Mỗi mô-đun nói ở phần đầu trong đó có gì.

## Tìm lỗi

- `omg --check hello.omg` tìm lỗi mà không chạy chương trình, và trình soạn thảo làm việc đó mỗi khi bạn
  lưu
- Lỗi khi đang chạy cho biết tệp, dòng, và cái gì đã gọi cái gì
- `omg` đứng một mình cho phép bạn thử từng dòng một
- `omg --profile hello.omg` cho biết thời gian dùng vào đâu
- `omg --test tests` chạy các kiểm thử: xem [omg](../commands/omg.md)

Với chương trình gồm nhiều tệp thì có [OMG Code](../programs/code.md). Nó chỉ ra lỗi ngay khi bạn
viết, và giúp bạn gỡ lỗi chương trình từng dòng.

## Chương trình cho màn hình làm việc

Danh sách chương trình hiện nó khi có tệp `~/.local/share/applications/hello.desktop`:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

Và một trang của phần trợ giúp này là một tệp văn bản trong
`~/.local/share/omg/help/en/programs/hello.md`.
