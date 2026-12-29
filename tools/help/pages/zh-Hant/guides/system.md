<!-- Translated from English page 413bdeec. -->

# 什麼在哪裡

系統的資料夾、正在執行的服務，以及在哪裡可以讀到發生過的事情。

- `/home`: 每個人一個資料夾
- `/bin`: 系統的程式
- `/usr/share`: 它們需要的東西：字型、圖片、本說明
- `/opt`: 使用者安裝的程式
- `/etc`: 電腦的設定：名稱、使用者、網路
- `/var/log`: 服務記錄的內容
- `/media`: USB 隨身碟和記憶卡
- `/tmp`: 暫時使用；每次啟動後都是空的
- `/proc`、`/dev`: 不在磁碟上：系統關於自身的說明，以及裝置

[更新](../commands/omg-update.md)會替換`/bin`和`/usr`。`/home`、`/etc`、`/opt`和`/var`保持不變。

## 服務

服務是沒有視窗而在工作的程式，例如負責聲音的服務。[service](../commands/service.md)會列出它們：

    service
    service log sound
    admin service restart sound

每個服務都是一個小檔案，例如`/usr/lib/services/sound.toml`。您自己的服務在`/etc/services`中：

    run = ["/home/ada/clock"]
    user = "ada"

`/etc`中的檔案逐行優先於`/usr`中的檔案。

## 正在發生什麼

- [記錄檔](../programs/logs.md)顯示服務和核心寫下的內容，錯誤處帶有標記
- [系統監視器](../programs/monitor.md)顯示正在執行什麼，以及用了多少資源
- [ps](../commands/ps.md)、[top](../commands/top.md)、[free](../commands/free.md)、[df](../commands/df.md)和[dmesg](../commands/dmesg.md)在終端機中顯示這些內容
