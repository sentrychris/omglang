<!-- Translated from English page 7a98ea17. -->

# プログラムを書く

このシステムの言語は OMG といい、使うのに必要なものはすべてインストールされています。

[テキストエディター](../programs/edit.md)で、次の内容を`hello.omg`というファイルに書いてください。

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5`で実行できます。端末でも実行できます。

    omg hello.omg

`omg --build hello.omg hello`は、それを単独で動くプログラムにします。

## 言語を1分で

- `alloc x := 1`は変数を作り、`x := 2`はそれを変えます
- `emit x`は一行書きます
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`、`for i in 0..10 { }`、`loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]`はリスト、`{name: "Ada", age: 36}`は辞書です。`d.name`
- `f"{name} is {age}"`は文章に値を入れます
- `and`、`or`、`not`、`none`、`true`、`false`
- `cond ? a : b`は二つのうちの一つです
- `try { } except e { }`と`raise ValueError("no")`
- `# ...`は読む人のためのものです

型を書くこともでき、書けば守られます。`proc add(a: Int, b: Int): Int`

## モジュール

    import "std/str" as str
    emit str.split("a,b,c", ",")

`/bin/std`には、文章、リスト、ファイル、パス、ほかのプログラム、数、JSON、TOML、CSV、正規表現、テストなどのためのモジュールがあります。それぞれの先頭に、何が入っているかが書いてあります。

## 間違いを見つける

- `omg --check hello.omg`は、実行しないで間違いを探します。エディターも保存のたびに同じことをします
- 実行中の間違いは、ファイル、行、どこから呼ばれたかを示します
- `omg`だけなら、一行ずつ試すことができます
- `omg --profile hello.omg`は、どこに時間がかかっているかを示します
- `omg --test tests`はテストを実行します。[omg](../commands/omg.md)を見てください

いくつものファイルからなるプログラムには、[OMG Code](../programs/code.md)があります。書いている間に間違いを知らせ、プログラムを一行ずつ動かして調べることができます。

## デスクトップのプログラム

`~/.local/share/applications/hello.desktop`というファイルがあると、プログラムの一覧に表示されます。

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

このヘルプのページも、`~/.local/share/omg/help/en/programs/hello.md`にあるテキストファイルです。
