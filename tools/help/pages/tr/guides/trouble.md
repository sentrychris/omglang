<!-- Translated from English page db183d46. -->

# Bir şey ters gittiğinde

Neyi denemeli, nereye bakmalı.

## Bir program yanıt vermiyor

Beş saniye sonra penceresi solar ve bir ileti onu bitirip bitirmeyeceğinizi sorar. Çubuktaki düğmesinde, sağ düğmenin menüsünde “Programı
sonlandır” vardır. [Sistem izleyicisi](../programs/monitor.md) size ait her şeyi bitirebilir, terminalde [kill](../commands/kill.md)
de öyle. İçinde kaydedilmemiş olan kaybolur; metin düzenleyici metninizi yine de saklar.

## Masaüstü yanıt vermiyor

`Ctrl+Alt+Backspace` onu ve içindeki bütün programları bitirir, oturum açma ekranını getirir.

## Bilgisayar güncellemeden sonra başlamıyor

Yeniden başlatın: başarısız bir denemeden sonra güncellemeden önceki sistem kendiliğinden geri gelir. Elle seçmek için bilgisayar başlarken boşluk çubuğunu basılı tutun. İkisi de başlamıyorsa [bir USB bellek diski onarır](install.md).

## Disk dolu

Çöp kutusunu boşaltın ve [Disk alanı](../programs/space.md) ile neyin büyük olduğuna bakın. Hiç yer olmadıkça programlar kaydedemez.

## Bellek dolu

Programların ve içlerinde açık olanların belleğe ihtiyacı vardır. Az kaldığında bir ileti bunu söyler ve en çok belleği
olan programın adını verir: onu ya da içinde açık olanlardan bazılarını kapatın. Hiç kalmadığında sistem en çok belleği
olan programı sonlandırır ve bir ileti hangisi olduğunu söyler. [Sistem izleyicisi](../programs/monitor.md) her birinin
ne kadar belleği olduğunu gösterir.

## Ağ yok

Ayarların “Ağ” sayfası bilgisayarın ne bildiğini söyler. Terminalde:

    cat /proc/net/status

- `card none`: ağ kartı yok ya da OMG OS’nin tanımadığı bir kart.
- `link down`: kabloya bakın.
- Wi-Fi: [omg-wifi](../commands/omg-wifi.md) durumun ne olduğunu ve en son neyin ters gittiğini
  söyler.
- `state asking`: yönlendirici henüz bir adres vermedi. Açık mı?
- `state taken`: elle yazılan adres başka bir bilgisayarda.
- Bir sayfa adıyla açılmıyor ama başkaları açılıyor: olmayan sunucudur, ağınız değil.
- Başkaları buradaki bir programa ulaşamıyor: ona bir kural gerekir, bakınız: [Ağ](network.md).

## Bluetooth’lu bir aygıt bağlanmıyor

Bir ışık yanıp sönene kadar Bluetooth düğmesini veya açma düğmesini basılı tutun: başkaları onu
ancak o zaman bulabilir. Sonra ayarların “Bluetooth” sayfasında “Aygıt ara” düğmesine basın. Aynı
sayfa, bilgisayarın bağdaştırıcısı çalışmıyorsa bunu ve nedenini de söyler. Aygıt o zamandan beri
başka bir bilgisayara bağlandıysa “Unut…” seçeneğini seçin ve onu yeniden bağlayın. Şifrelenmiş
bir diskin parolası Bluetooth çalışmadan önce sorulur: bunun için bilgisayarın kendi klavyesi veya
kablolu bir klavye gerekir.
Bir telefona bağlı olan kulaklık çoğu zaman başka kimseye yanıt vermez: önce onu oradan ayırın.

## Ses yok

Sessize mi alınmış? Çubukta hoparlörlü bir işaret, içinde de her program için bir kaydırıcı vardır. İşaret yoksa ses kartı bulunamamıştır ya da
hizmet bitmiştir: `service log sound` nedenini söyler, `admin service restart sound` onu yeniden başlatır.

## Başkaları beni duymuyor

Ayarların “Ses” sayfasında “Mikrofonu deneyin” düğmesine basın ve konuşun: yanındaki gösterge hareket etmelidir. Zar zor hareket
ediyorsa üstündeki kaydırıcıyı sağa çekin. Birden çok mikrofon varsa doğru olanı seçin. Bazı kulaklıkların kendi anahtarı vardır.
Bir program dinlediği sürece ekranın kenarındaki çubukta kırmızı bir mikrofon bulunur; ona tıklamak hangisi olduğunu söyler.

## Yanlış harfler

Ayarların “Klavye” sayfasında klavyenizi seçin. İki alfabeli klavyelerde çubuktaki işaret hangisinin açık olduğunu söyler.

## Bir komut “Permission denied” diyor

Dosya başkasınındır. `ls -l` kimin olduğunu söyler. Sistemin kendi dosyaları için [admin](../commands/admin.md) vardır.

## Birisi bakmalı

Sistemi bilen birine en çok şeyi bunlar söyler:

    uname -a
    dmesg > kernel.txt
    service > services.txt

Dosya olarak gönderilebilirler. Önce okuyun: içlerinde dosyalarınızın ve programlarınızın adları olabilir.
