<!-- Translated from English page c779f794. -->

# Takvim

Neyin ne zaman olduğunu gösterir: randevular, doğum günleri, tatiller ve davetler; aya, haftaya,
güne göre ya da liste olarak. Yapılacakları da gösterir.

- Bir güne ya da bir saate iki tıklama oraya bir şey yazar. Daha uzun süren bir şey için birkaç
  günün ya da saatin üzerinden sürükleyin
- Bir etkinliği başka bir güne ya da saate sürükleyin; uzatmak ya da kısaltmak için kenarından
  sürükleyin
- Bir etkinliğe iki tıklama onu açar. “Yineleme” tekrar tekrar olanlar içindir, “Hatırlatma” ise
  başlamadan önce gelen bir ileti içindir, bu pencere kapalıyken de
- Yinelenen bir şeyde size “Yalnızca bu”, “Bu ve sonrakilerin tümü” ya da “Serinin tamamı”
  seçeneklerinden hangisini istediğiniz sorulur
- `Ctrl+Z` son yaptığınızı geri alır, silmeyi de

Solda takvimleriniz durur. Bir takvimin önündeki kutuya tıklamak onu gizler. Farenin sağ düğmesinin
menüsünde adı, rengi ve “Dosya olarak kaydet…” vardır. Doğum günleri [kişilerinizin](contacts.md)
doğum günleridir. Onların sağ düğme menüsünde “Doğum günü hatırlatmaları…” vardır: o gün ya da
birkaç gün önce gelen bir ileti için.

Saatler sizin saatinize göredir. Başka bir ülkedeki etkinlik için oranın saat dilimini seçin:
etkinlik, o sırada burada saat kaçsa o saatte gösterilir, saatler iki ülkeden yalnızca birinde
değiştirildiğinde de.

## Görevler

Görev, yapılacak bir şeydir; son tarihi olabilir de olmayabilir de. Ay ve haftanın yanındaki
“Görevler” hepsini gösterir. Yeni bir görev için üstteki alana yazıp `Enter` tuşuna basın. Bir
görevin kutusuna tıklamak onu bitti olarak işaretler. Yinelenen bir görev bir sonraki sefer için
geri gelir.

- Bir göreve iki tıklama onu açar: tarihi, önceliği, hatırlatması ve notları oradadır
- Tarihi olan görevler ayda, haftada ve günde de görünür. Onları başka bir güne sürükleyin
- “Bitenler de”, bitti olarak işaretlenenleri de gösterir

## Tuşlar

- `Ctrl+N`: yeni bir etkinlik
- `Ctrl+Shift+N`: yeni bir görev
- `Space`: görev listesinde bir görevi bitti olarak işaretler
- `Up`, `Down`, `Left`, `Right`: başka bir güne ya da saate. `Shift` ile birkaçı seçilir
- `Enter`: etkinliği açar ya da bulunduğunuz yere bir şey yazar
- `Alt+Up`, `Alt+Down`: önceki ya da sonraki etkinliğe
- `Page Up`, `Page Down`: önceki ya da sonraki ay, hafta ya da gün
- `Alt+1` ile `Alt+5` arası: gün, hafta, ay, liste ve görevler
- `Ctrl+T`: bugün
- `Ctrl+G`: başka herhangi bir gün
- `Ctrl+F`: arama
- `Ctrl+P`: yazdırma

## Aynısı telefonunuzda

“Hesaplar…”, telefonunuzun takvimlerini sakladığı sunucuyu e-posta adresinizle ya da sunucunun
adıyla ekler. Bundan sonra burada değiştirdikleriniz hemen oraya gider, orada değiştirilenler de on
beş dakika içinde buraya gelir. Bağlantı yokken çalışmayı sürdürebilirsiniz, değişiklikleriniz sonra
gönderilir. CalDAV sunucularıyla çalışır, örneğin Nextcloud, Radicale ve birçok e-posta
sağlayıcısının sunucuları. Bazıları, kendi sayfalarında tek bir program için oluşturduğunuz bir
parola ister.

Google bunun gibi programlara yalnızca okuma izni verir, takviminin ayarlarında gösterilen gizli
adresle. Microsoft da orada yayımlanan bir takvimle aynısını yapar: “Takvime abone ol…” böyle bir
adres alır. Tatiller, maçlar ve ders programları için de kullanılır.

## Davetler

“Davetliler” gelmesi gerekenler içindir. Kaydettiğinizde onlara e-posta gönderilip gönderilmeyeceği
sorulur. Yanıtları e-posta olarak gelir ve [E-posta](mail.md) bunları takvime işler. Başkalarının
size gönderdiği davetlerle de aynısını yapar. Onları orada ya da burada yanıtlayabilirsiniz.

Davetlilerin altındaki “Uygun zaman bul…”, her biri için bir satırla bir günü ve kimin ne zaman
meşgul olduğunu gösterir. “Sonraki uygun zaman” herkese uyan bir sonraki zamanı bulur. `Left` ve
`Right` yarım saat, `Up` ve `Down` bir gün ilerler ya da geri gider. Bu, hesabınız davetlilerinizin
takvimlerinin de bulunduğu bir sunucudaysa çalışır, örneğin bir şirkette ya da ailede. Sunucu ne
zaman meşgul olduklarını söyler, neyle meşgul olduklarını söylemez. Diğer herkes hakkında bilgi
yoktur.

## Yazdırma

`Ctrl+P` bir ayı, haftaları, saatleriyle günleri, bir listeyi ya da görevlerinizi, bir günden
başka bir güne kadar yazdırır. “PDF olarak kaydet…” bunun yerine bir dosya oluşturur.

## Dosyalar

“Dosyadan al…”, neredeyse her takvimin yazabildiği `.ics` dosyalarını okur. Onları pencerenin
üzerine de bırakabilirsiniz. Terminalde [omg-agenda](../commands/omg-agenda.md) aynı takvimlerle
çalışır.
