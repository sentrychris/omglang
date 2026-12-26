<!-- Translated from English page 2e9cc0fd. -->

# 文本编辑器

用来写信、记笔记，也用来写程序。

关闭窗口时，它从不询问是否保存：没有保存的文本下次还在，名称前面有一个圆点，即使程序崩溃过也一样。只有用`Ctrl+S`保存时，文件本身才会改变。

## 按键

- `Ctrl+N`、`Ctrl+O`、`Ctrl+S`: 新建文本、打开、保存
- `Ctrl+Shift+S`: 以其他名称保存
- `Ctrl+W`: 关闭此文本；`Ctrl+Page Up`、`Ctrl+Page Down`转到其他文本
- `Ctrl+F`、`F3`: 查找、查找下一个；`Ctrl+H`替换
- `Ctrl+G`: 转到某一行
- `Tab`、`Shift+Tab`: 把选中的行向右移、向左移
- `Ctrl+D`: 再写一次这一行；`Ctrl+Shift+K`删除这一行
- `Alt+Up`、`Alt+Down`: 移动这一行
- `Ctrl++`、`Ctrl+-`: 放大、缩小

## 用于程序

- `F5`: 运行；`Ctrl+F5`在名称后面加上词语运行；`Shift+F5`停止
- `F6`: 构建
- `F7`: 检查，`F8`转到下一个错误；保存时也会检查
- `Ctrl+Shift+I`: 整理格式
- `Ctrl+/`: 把行变成注释，或者变回来
- `Ctrl+B`: 到另一个括号

查找的内容是一个模式：`.`是任意字符，`[0-9]+`是数字，`\.`是一个点。
