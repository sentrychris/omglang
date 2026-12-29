<!-- Translated from English page 413bdeec. -->

# どこに何があるか

システムのフォルダー、動いているサービス、そして何が起きたかを読める場所です。

- `/home`: 一人に一つのフォルダー
- `/bin`: システムのプログラム
- `/usr/share`: それらに必要なもの: フォント、画像、このヘルプ
- `/opt`: ユーザーがインストールしたプログラム
- `/etc`: コンピューターの設定: 名前、ユーザー、ネットワーク
- `/var/log`: サービスが書き残したもの
- `/media`: USB メモリとメモリーカード
- `/tmp`: 一時的なもの。起動のたびに空になります
- `/proc`、`/dev`: ディスクの上にはないもの: システムが自分について示すことと、機器

[アップデート](../commands/omg-update.md)は`/bin`と`/usr`を置き換えます。`/home`、`/etc`、`/opt`、`/var`はそのまま残ります。

## サービス

サービスとは、音のためのもののように、ウィンドウなしで働くプログラムです。[service](../commands/service.md)で一覧が出ます。

    service
    service log sound
    admin service restart sound

それぞれは`/usr/lib/services/sound.toml`のような小さなファイルです。自分のものは`/etc/services`に置きます。

    run = ["/home/ada/clock"]
    user = "ada"

`/etc`にあるものは、一行ごとに`/usr`にあるものより優先されます。

## 何が起きているか

- [ログ](../programs/logs.md)は、サービスとカーネルが書いたものを、誤りに印を付けて表示します
- [システムモニター](../programs/monitor.md)は、何が動いていて、何をどれだけ使っているかを表示します
- [ps](../commands/ps.md)、[top](../commands/top.md)、[free](../commands/free.md)、[df](../commands/df.md)、[dmesg](../commands/dmesg.md)は、同じことを端末で行います
