<!-- Translated from English page 413bdeec. -->

# 什么在哪里

系统的文件夹、正在运行的服务，以及在哪里可以读到发生过的事情。

- `/home`: 每个人一个文件夹
- `/bin`: 系统的程序
- `/usr/share`: 它们需要的东西：字体、图片、本帮助
- `/opt`: 用户安装的程序
- `/etc`: 计算机的设置：名称、用户、网络
- `/var/log`: 服务记录的内容
- `/media`: U 盘和存储卡
- `/tmp`: 临时使用；每次启动后都是空的
- `/proc`、`/dev`: 不在磁盘上：系统关于自身的说明，以及设备

[更新](../commands/omg-update.md)会替换`/bin`和`/usr`。`/home`、`/etc`、`/opt`和`/var`保持不变。

## 服务

服务是没有窗口而在工作的程序，例如负责声音的服务。[service](../commands/service.md)会列出它们：

    service
    service log sound
    admin service restart sound

每个服务都是一个小文件，例如`/usr/lib/services/sound.toml`。您自己的服务在`/etc/services`中：

    run = ["/home/ada/clock"]
    user = "ada"

`/etc`中的文件逐行优先于`/usr`中的文件。

## 正在发生什么

- [日志](../programs/logs.md)显示服务和内核写下的内容，错误处带有标记
- [系统监视器](../programs/monitor.md)显示正在运行什么，以及用了多少资源
- [ps](../commands/ps.md)、[top](../commands/top.md)、[free](../commands/free.md)、[df](../commands/df.md)和[dmesg](../commands/dmesg.md)在终端中显示这些内容
