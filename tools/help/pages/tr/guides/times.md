<!-- Translated from English page 13d86247. -->

# Bir defalık veya yinelenen görevleri zamanlama

Bilgisayar, seçtiğiniz bir zamanda sizin için bir şey yapabilir; bir kez ya da tekrar tekrar, oturumunuz açık değilken de.
Bunun için açık olması gerekir.

## Bir kez

[at](../commands/at.md) komutları alır ve daha sonra çalıştırır. Bunu bir
[terminale](terminal.md) yazın ve komut listesini `Ctrl+D` ile bitirin:

    at 5pm
    cp -r ~/documents ~/copy

`atq` neyin beklediğini gösterir, `atrm` onu kaldırır.

## Tekrar tekrar

[crontab](../commands/crontab.md) her görev için bir satırı olan bir tablo tutar. Bu, tabloyu bir
düzenleyicide açar:

    crontab -e

Bir satır dakika, saat, gün, ay ve haftanın günüyle başlar; `*` “her zaman” demektir. Ardından komut
gelir:

    30 9 * * mon-fri  sh ~/bin/report.sh
    @daily            sh ~/bin/tidy.sh

İlki iş günlerinde dokuz buçukta, ve yalnızca bilgisayar o zaman ya da en geç üç saat sonra açıksa çalıştırılır. İkincisi
günde bir kez çalıştırılır ve bilgisayar kapalıysa sonradan telafi edilir.

`crontab --next` her birinin bir dahaki sefere ne zaman başlayacağını söyler; böylece bir satırın istediğiniz anlama gelip
gelmediğini görürsünüz.

## Sonuç ne oldu

Ekranda hiçbir şey görünmez. Komutların yazdıkları, sizin adınızı taşıyan bir dosyadadır:

    less /var/log/cron/ada.log

Bir şey terminalde çalışıyor ama zamanında çalışmıyorsa, belki `/bin`, `/usr/bin`, `/opt/bin` ya da `~/.local/bin` içinde
olmayan bir programdır: tabloya tam yolunu yazın.

## Saatler değiştiğinde

Zamanlar, masaüstünüzdeki saatin zamanlarıdır. İki buçuktaki bir görev, o saatin atlandığı gece saat üçte gelir; o saatin iki
kez yaşandığı gece ise yalnızca bir kez.
