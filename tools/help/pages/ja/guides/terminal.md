<!-- Translated from English page 98553190. -->

# 端末

コマンドを入力すると、コンピューターが文字で答えるウィンドウです。

プログラムの一覧から「端末」を開きます。入力を待っている行は`$`で終わっています。次のように入力して`Enter`を押してください。

    ls

これがあなたのファイルの名前です。コマンドは一つの言葉で、その後ろに書くことで詳しく伝えます。`ls -l Pictures`は、Pictures というフォルダーを大きさと日付付きで並べます。

## 最初の十個

- [ls](../commands/ls.md): フォルダーの中にあるもの
- [cd](../commands/sh.md): フォルダーに入る。`cd Pictures`、外に出るのは`cd ..`、ホームに戻るのは`cd`
- [pwd](../commands/pwd.md): 今いる場所
- [cat](../commands/cat.md)、[less](../commands/less.md): 文章を表示する。less は`q`で終わる
- [cp](../commands/cp.md)、[mv](../commands/mv.md)、[rm](../commands/rm.md): コピーする、移す、消す。ここにはごみ箱がない
- [mkdir](../commands/mkdir.md): フォルダーを作る
- [grep](../commands/grep.md): ある言葉を含む行
- [nano](../commands/nano.md): その場で文章を書き換える。[vi](../commands/vi.md)もあります
- [man](../commands/man.md): コマンドのページ。`man cp`

## 入力を減らす

- `Tab`は名前を補い、二回押すと候補を表示します
- `Up`は前のコマンドを呼び戻し、`Ctrl+R`はもっと前のものを探します
- `!!`は最後のコマンドを表します。`admin !!`はそれを管理者としてもう一度実行します
- `*`はどんな文字の並びにも当てはまります。`ls *.jpg`
- 「ファイル」から端末へファイルをドラッグできます

空白を含む名前には引用符が必要です。`cat "my letter.txt"`。

## 止める

- `Ctrl+C`は、動いているプログラムを終わらせます
- `Ctrl+Z`は一時停止します。`fg`で続け、`bg`では裏で続けます
- 空の行で`Ctrl+D`を押すと終わります

## コマンドを組み合わせる

あるコマンドが書いたものを、間に`|`を置くと次のコマンドが読めます。フォルダーの中で大きいファイルを五つ表示します。

    du -a Pictures | sort -n -r | head -n 5

`>`は、それをファイルに書きます。

    ls -l > list.txt

このとき`list.txt`にあったものは消えます。`>>`なら末尾に書き足します。

## 自分のコマンド

次の行をファイルに書きます。名前は、たとえば`hello`とします。

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

それをプログラムにします。

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md)に、この言語全体の短い説明があります。
