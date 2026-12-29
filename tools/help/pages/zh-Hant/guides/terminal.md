<!-- Translated from English page 98553190. -->

# 終端機

您在這個視窗裡輸入命令，電腦用文字回答。

在程式清單中開啟「終端機」。等待您輸入的那一行以`$`結尾。輸入下面的內容，然後按`Enter`：

    ls

這些就是您的檔案的名稱。命令是一個詞，後面的內容說明更多細節：`ls -l Pictures`列出 Pictures 資料夾，並顯示大小和日期。

## 最先學的十個命令

- [ls](../commands/ls.md): 資料夾裡有什麼
- [cd](../commands/sh.md): 進入資料夾：`cd Pictures`，`cd ..`出來，`cd`回到主資料夾
- [pwd](../commands/pwd.md): 您在哪裡
- [cat](../commands/cat.md)、[less](../commands/less.md): 顯示文字；在 less 中按`q`結束
- [cp](../commands/cp.md)、[mv](../commands/mv.md)、[rm](../commands/rm.md): 複製、移動、刪除；這裡沒有垃圾桶
- [mkdir](../commands/mkdir.md): 建立資料夾
- [grep](../commands/grep.md): 含有某個詞的行
- [nano](../commands/nano.md): 就在這裡修改文字；也有[vi](../commands/vi.md)
- [man](../commands/man.md): 命令的頁面：`man cp`

## 少打字

- `Tab`補全名稱，按兩次顯示所有可能
- `Up`調出上一個命令，`Ctrl+R`尋找更早的命令
- `!!`代表上一個命令：`admin !!`以管理員身分再次執行它
- `*`代表任意字元：`ls *.jpg`
- 可以把檔案從「檔案」程式拖到終端機裡

名稱中有空格時需要加引號：`cat "my letter.txt"`。

## 停止執行

- `Ctrl+C`結束正在執行的程式
- `Ctrl+Z`讓它暫停；`fg`讓它繼續，`bg`也讓它繼續，但在背景
- 在空行上按`Ctrl+D`結束

## 組合命令

兩個命令之間放上`|`，後一個就能讀取前一個寫出的內容。一個資料夾中最大的五個檔案：

    du -a Pictures | sort -n -r | head -n 5

`>`把結果寫入檔案：

    ls -l > list.txt

這時`list.txt`中原來的內容就沒有了；`>>`則寫在結尾。

## 您自己的命令

把這幾行寫進一個檔案，例如`hello`：

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

再把它變成程式：

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md)簡要介紹了整個語言。
