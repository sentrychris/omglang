<!-- Translated from English page 98553190. -->

# 终端

您在这个窗口里输入命令，电脑用文字回答。

在程序列表中打开“终端”。等待您输入的那一行以`$`结尾。输入下面的内容，然后按`Enter`：

    ls

这些就是您的文件的名称。命令是一个词，后面的内容说明更多细节：`ls -l Pictures`列出 Pictures 文件夹，并显示大小和日期。

## 最先学的十个命令

- [ls](../commands/ls.md): 文件夹里有什么
- [cd](../commands/sh.md): 进入文件夹：`cd Pictures`，`cd ..`出来，`cd`回到主文件夹
- [pwd](../commands/pwd.md): 您在哪里
- [cat](../commands/cat.md)、[less](../commands/less.md): 显示文本；在 less 中按`q`退出
- [cp](../commands/cp.md)、[mv](../commands/mv.md)、[rm](../commands/rm.md): 复制、移动、删除；这里没有回收站
- [mkdir](../commands/mkdir.md): 创建文件夹
- [grep](../commands/grep.md): 含有某个词的行
- [nano](../commands/nano.md): 就在这里修改文本；也有[vi](../commands/vi.md)
- [man](../commands/man.md): 命令的页面：`man cp`

## 少打字

- `Tab`补全名称，按两次显示所有可能
- `Up`调出上一条命令，`Ctrl+R`查找更早的命令
- `!!`代表上一条命令：`admin !!`以管理员身份再次运行它
- `*`代表任意字符：`ls *.jpg`
- 可以把文件从“文件”程序拖到终端里

名称中有空格时需要加引号：`cat "my letter.txt"`。

## 停止运行

- `Ctrl+C`结束正在运行的程序
- `Ctrl+Z`让它暂停；`fg`让它继续，`bg`也让它继续，但在后台
- 在空行上按`Ctrl+D`退出

## 组合命令

两个命令之间放上`|`，后一个就能读取前一个写出的内容。一个文件夹中最大的五个文件：

    du -a Pictures | sort -n -r | head -n 5

`>`把结果写入文件：

    ls -l > list.txt

这时`list.txt`中原来的内容就没有了；`>>`则写在末尾。

## 您自己的命令

把这几行写进一个文件，例如`hello`：

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

再把它变成程序：

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md)简要介绍了整个语言。
