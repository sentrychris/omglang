<!-- Translated from English page 7a98ea17. -->

# 编写程序

这个系统的语言叫做 OMG，使用它所需的一切都已安装好。

用[文本编辑器](../programs/edit.md)把下面的内容写入文件`hello.omg`：

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

按`F5`运行它，在终端中也可以：

    omg hello.omg

`omg --build hello.omg hello`会把它变成一个可以独立运行的程序。

## 一分钟了解这门语言

- `alloc x := 1`创建一个变量，`x := 2`改变它
- `emit x`写出一行
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`、`for i in 0..10 { }`、`loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]`是列表，`{name: "Ada", age: 36}`是字典：`d.name`
- `f"{name} is {age}"`把值放进文字中
- `and`、`or`、`not`、`none`、`true`、`false`
- `cond ? a : b`二者之一
- `try { } except e { }`，以及`raise ValueError("no")`
- `# ...`是写给阅读者的

可以写出类型，写了就会生效：`proc add(a: Int, b: Int): Int`。

## 模块

    import "std/str" as str
    emit str.split("a,b,c", ",")

`/bin/std`中有用于文本、列表、文件、路径、其他程序、数字、JSON、TOML、CSV、正则表达式、测试等的模块。每个模块的开头都说明了其中有什么。

## 查找错误

- `omg --check hello.omg`不运行程序就能查找错误，编辑器在您每次保存时也会这样做
- 运行时的错误会说明文件、行号，以及谁调用了谁
- 单独使用`omg`可以逐行尝试
- `omg --profile hello.omg`说明时间花在哪里
- `omg --test tests`运行测试：参见[omg](../commands/omg.md)

由多个文件组成的程序可以用[OMG Code](../programs/code.md)编写。它在您编写时就指出错误，还能逐行调试程序。

## 桌面程序

有文件`~/.local/share/applications/hello.desktop`时，程序列表就会显示它：

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

本帮助的页面也是文本文件，位于`~/.local/share/omg/help/en/programs/hello.md`。
