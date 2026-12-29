<!-- Translated from English page 7a98ea17. -->

# 編寫程式

這個系統的語言叫做 OMG，使用它所需的一切都已安裝好。

用[文字編輯器](../programs/edit.md)把下面的內容寫入檔案`hello.omg`：

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

按`F5`執行它，在終端機中也可以：

    omg hello.omg

`omg --build hello.omg hello`會把它變成一個可以獨立執行的程式。

## 一分鐘了解這門語言

- `alloc x := 1`建立一個變數，`x := 2`改變它
- `emit x`寫出一行
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`、`for i in 0..10 { }`、`loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]`是串列，`{name: "Ada", age: 36}`是字典：`d.name`
- `f"{name} is {age}"`把值放進文字中
- `and`、`or`、`not`、`none`、`true`、`false`
- `cond ? a : b`二者之一
- `try { } except e { }`，以及`raise ValueError("no")`
- `# ...`是寫給閱讀者的

可以寫出型別，寫了就會生效：`proc add(a: Int, b: Int): Int`。

## 模組

    import "std/str" as str
    emit str.split("a,b,c", ",")

`/bin/std`中有用於文字、串列、檔案、路徑、其他程式、數字、JSON、TOML、CSV、正規表示式、測試等的模組。每個模組的開頭都說明了其中有什麼。

## 尋找錯誤

- `omg --check hello.omg`不執行程式就能尋找錯誤，編輯器在您每次儲存時也會這樣做
- 執行時的錯誤會說明檔案、行號，以及誰呼叫了誰
- 單獨使用`omg`可以逐行嘗試
- `omg --profile hello.omg`說明時間花在哪裡
- `omg --test tests`執行測試：參見[omg](../commands/omg.md)

由多個檔案組成的程式可以用[OMG Code](../programs/code.md)編寫。它在您編寫時就指出錯誤，還能逐行偵錯程式。

## 桌面程式

有檔案`~/.local/share/applications/hello.desktop`時，程式清單就會顯示它：

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

本說明的頁面也是文字檔案，位於`~/.local/share/omg/help/en/programs/hello.md`。
