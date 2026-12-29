<!-- Translated from English page 72336665. -->

# Tarama

Ağınızdaki ya da USB'deki bir tarayıcıyla sayfaları tarar, PDF ya da resim olarak kaydeder.

1. Camın üstüne bir sayfa ya da besleyiciye bir deste koyun
2. “Tara” düğmesine ya da `Enter` tuşuna basın
3. Başka sayfalar için bunu yineleyin
4. “Kaydet…” düğmesine ya da `Ctrl+S` tuşlarına basın

- “Tarayıcı”: bulunan bir tarayıcı listeye kendiliğinden katılır
- “Nereden”: cam ya da besleyici. Başka bir şey seçmediyseniz, besleyicide kâğıt olur olmaz o seçilir
- “Çözünürlük”: ne kadar ince olduğu. Mektuplar için 300 dpi, fotoğraflar için 600 iyidir. Daha fazlası
  dosyaları çok büyütür
- “Kâğıt”: sayfanın büyüklüğü. “Tamamı”, tarayıcının ulaşabildiği her yerdir

## Sayfalar

Bir sayfanın altındaki düğmeler onu döndürür, öbürleri arasında başka bir yere taşır ya da kaldırır.

- `Page Up`, `Page Down`: klavye sayfadayken sayfalar
- `Ctrl+L`, `Ctrl+R`: sayfayı sola ya da sağa döndürür
- `Delete`: sayfayı kaldırır

PDF'de bütün sayfalar tek dosyadadır. JPEG ya da PNG olarak her sayfa bir resim olur, birden çoksa numara alırlar.
Bunu adı yazdığınız yerde seçersiniz.

`Escape` tarayıcıyı durdurur. Tarama yapılmıyorken pencereyi kapatır, kaydetmediğiniz sayfalar varsa önce sorar.

## Sözcükler

“Sözcükler aranabilsin” işaretlidir. Her sayfanın sözcükleri sayfa tarandıktan sonra okunur ve
PDF’ye, kimsenin görmediği bir yere kaydedilir. Böylece mektubu sonra içinde yazanlarla
bulabilir, ondan kopyalayabilir ve sesli okutabilirsiniz. Tarayıcıda ters duran bir sayfa
döndürülür.

Bu, bilgisayarınızda olur. Hiçbir yere hiçbir şey gönderilmez. El yazısı okunmaz, JPEG ve PNG
resimlerinde de sözcükler için yer yoktur.

## Kopyalar

“Yazdır…” veya `Ctrl+P`, sayfaları [yazdıran](print.md) pencereye verir. Yazıcıyı ve kaç kopya olacağını orada
seçersiniz. İki yüzü taranan sayfalar, yazıcı yapabiliyorsa iki yüze yazdırılır. Bunun için sayfaların
kaydedilmesi gerekmez.

## Parola isteyen bir tarayıcı

O zaman bir iletişim kutusu parolayı sorar. Birçok tarayıcı yalnızca parola ister, ad istemez. Pencere, siz onu
kapatınca parolayı unutur; parola hiçbir yere yazılmaz. Kutu, parolayı başkalarının okuyabileceğini söylüyorsa
tarayıcı kendisine gönderilenleri şifrelemiyordur. O zaman başka hiçbir şeyi açmayan bir parola kullanın.

Pencere bir tarayıcının hâlâ aynı olup olmadığını soruyorsa tarayıcı öncekinden farklı bir sertifika
gösteriyordur. Yeniden kurulduysa bu doğrudur. Bunu kimse yapmadıysa ağla ilgilenen kişiye sorun.

## Tarayıcı bulunamadığında

Kutusunda “AirPrint” ya da “Mopria” yazan tarayıcılarla çalışır; tarayıcılı yazıcıların çoğu böyledir. Kendi
sürücüsüne ihtiyaç duyanlar çalışmaz.

- Açık mı ve bu bilgisayarla aynı ağda mı?
- “Tarayıcı ekle…” onun adresini alır. Tarayıcı adresini kendi menüsünde, çoğunlukla “Ağ” altında gösterir
- USB kablosunda ortaya çıkması birkaç saniye sürebilir

Terminalde [scan](../commands/scan.md) ve [scanners](../commands/scanners.md) komutları vardır.
[ocr](../commands/ocr.md) elinizde zaten olan resimleri okur.
