<!-- Translated from English page ab752edb. -->

# OMG Code

OMG ile yazılan programlar ve ait oldukları projeler için: siz yazarken neyin yanlış olduğunu
söyler, programları derleyip çalıştırır ve satır satır izler.

“Dosya” menüsündeki “Klasör aç” bir proje açar, “Yeni proje” bir tane oluşturur. Dosyalar
soldadır. [Metin düzenleyicide](edit.md)
olduğu gibi, kaydedilmemiş bir metin bir dahaki sefere yine oradadır.

## Yazarken

- `Ctrl+Space`: devamında gelebilecek adlar; `Enter` birini seçer, kendiliğinden de çıkarlar
- `Ctrl+I`: imlecin üzerinde durduğu adın ne olduğu; fareyi bir adın üzerinde bekletmek de aynısını yapar
- `F8`, `Shift+F8`: sonraki sorun, önceki sorun; `Alt+Enter` düzeltme önerir
- `Ctrl+Shift+I`: satırları düzene sokar

Bir sözcüğün altındaki kırmızı çizgi bir hatadır, sarı çizgi ise bakmaya değer bir şey.

## Yolunu bulmak

- `F12`: bir adın tanımlandığı yer; `Ctrl` ile tıklamak da oraya gider, `Alt+Left` geri döner
- `Shift+F12`: o adın kullanıldığı bütün yerler
- `F2`: adı bütün dosyalarda birden değiştirir
- `Ctrl+P`: adından birkaç harfle bir dosya
- `Ctrl+Shift+O`, `Ctrl+T`: bu dosyadaki, bütün projedeki bir ad
- `Ctrl+Shift+F`, `Ctrl+Shift+H`: bir metni bütün dosyalarda arar, değiştirir

## Çalıştırmak

- `F5`: programı hata ayıklayıcıda çalıştırır; `Ctrl+F5` onsuz çalıştırır
- `F7`: derler, kendi başına çalışan bir dosya yapar
- `Shift+F5`: sonlandırır
- `Ctrl+Shift+U`, `Ctrl+Shift+M`: programın yazdıkları, bütün sorunlar

“Görünüm” menüsündeki “Terminal”, projenin klasöründe bir kabuk açar. Hangi programın
çalışacağını yukarıda seçersiniz: baktığınız program ya da hep aynısı. “Program” menüsündeki
“Bağımsız değişkenler”, programın adının ardından gelen sözcüklerdir.

## Hata ayıklayıcıda

- `F9`: bu satıra bir kesme noktası; program ondan önce durur. Satır numarasının yanına
  tıklamak da aynısını yapar
- `F5`: devam eder
- `F10`, `F11`, `Shift+F11`: sonraki satıra, çağrının içine, prosedürün dışına
- `F6`: olduğu yerde duraklatır

Program dururken kenar çubuğu değişkenlerini ve kimin kimi çağırdığını gösterir; fareyi bir
adın üzerine getirince değeri görünür. Bir değişkeni `F2` ya da çift tıklama değiştirir. Kesme
noktasının menüsündeki “Koşul”, onu yalnızca bazen durdurur, örneğin `n > 100` ise. Hiçbir
yerde yakalanmayan bir hatada da, program sona ermeden önce durur.
[`omg-debug`](../commands/omg-debug.md) aynısını terminalde yapar.

## git ile

Metnin yanındaki renkler, son commit’ten beri hangi satırların yeni ya da değişmiş olduğunu
gösterir. `Ctrl+Shift+G` değişen dosyaları listeler; birlikte olması gerekenleri işaretleyin,
ne yaptığınızı yazın, `Ctrl+K` ve `Ctrl+Enter` ile commit edin. “Git deposu” menüsünde dallar
ve geçmiş vardır; commit’lerinizi başkalarına da oradan gönderirsiniz. Daha
fazlası [git](../commands/git.md) komutunda.
