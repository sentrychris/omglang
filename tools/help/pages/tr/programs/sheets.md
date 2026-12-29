<!-- Translated from English page b4959e02. -->

# Hesap tablosu

Kendi kendine hesaplayan tablolar için: bir bütçe, notlar, çalışma saatleri, bir yolculuğun ne
tuttuğu.

Microsoft Excel’in 2007’den beri kullandığı dosyaları (`.xlsx`) ve LibreOffice’inkileri (`.ods`),
ayrıca düz metin olarak tabloları (`.csv`) açar ve kaydeder. “Dosya” menüsündeki “PDF olarak
kaydet…”, her bilgisayarda aynı görünen sayfalar oluşturur.

## Formüller

`=` ile başlayan şey bir formüldür. Sonucunu gösterir ve kullandığı bir hücre değiştiğinde onu
yeniden hesaplar.

- `=B2*C2`: `B2` içindeki ile `C2` içindekinin çarpımı
- `=SUM(B2:B9)`: `B2` ile `B9` arasındaki bütün sayıların toplamı. `Alt+=` bunu sizin için yazar
- `=IF(D2>100, "much", "little")`: iki şeyden biri
- `=Prices!B2`: “Prices” sayfasının bir hücresi

Hücrelerin adlarını yazmanız gerekmez: formülü yazarken hücrelere tıklayın ya da birkaçının
üzerinden sürükleyin. Bir işlevin ilk harflerini yazdığınızda uyanlar bir listede görünür. “Ekle”
menüsündeki “İşlev…” hepsini içerir ve onları yaptıkları işe göre de arar. Adları her dilde
İngilizcedir.

Bir buçuğun `1,5` diye yazıldığı yerlerde bir işlevin parçaları arasında `;` durur:
`=ROUND(B2; 2)`.

Başka bir yere kopyalanan formül orada başka hücreleri kullanır: bir satır aşağıda, bir satır
aşağıdakileri alır. `$` bunu önler: `$B$1` her yerde `B1` demektir. `F4` onu oraya koyar.

Hesaplanamayan bir hücrenin söyledikleri:

- `#DIV/0!`: bir şey sıfıra bölünüyor
- `#NAME?`: böyle bir işlev ya da ad yok
- `#REF!`: kastedilen hücre silinmiş
- `#VALUE!`: sayı gereken yerde bir metin var
- `#N/A`: aranan şey yok
- `#SPILL!`: sonuç için birkaç hücre gerekiyor ve bunlardan biri boş değil

## Tuşlar

- `Enter`, `Tab`: yazdığınızı hücreye koyar ve aşağıya ya da yana geçer; `Shift` ile ters yöne
- `F2`: hücrenin içindekini değiştirir; `Escape` eskisi gibi bırakır
- `Alt+Enter`: hücrede yeni bir satır
- `Ctrl+Enter`: seçili bütün hücrelere aynı şeyi yazar
- `Ctrl` ile bir ok tuşu: tablonun sonuna; `Shift` de basılıysa oraya kadar her şey seçilir
- `Ctrl+Space`, `Shift+Space`: bütün sütun, bütün satır; `Ctrl+A` tablo
- `Ctrl+D`, `Ctrl+R`: ilk hücreyi aşağıya ya da yana kopyalar
- `Ctrl+Shift+V`: yalnızca değerleri yapıştırır
- `Ctrl+Z`, `Ctrl+Y`: son yaptığınızı geri alır ve yeniden yapar
- `Ctrl+F`, `F3`: bulur ve sonrakini bulur; `Ctrl+H` değiştirir
- `Ctrl+G`: bir hücreye gider, örneğin `C200`
- `Ctrl+Page Down`, `Ctrl+Page Up`: sonraki sayfa, önceki sayfa
- `Ctrl+1`: hücrelerin görünümüyle ilgili her şey
- `Ctrl+B`, `Ctrl+I`, `Ctrl+U`: kalın, italik, altı çizili
- `Ctrl++`, `Ctrl+-`: hücre ekler, hücre siler
- `Ctrl+;`: bugünün tarihi
- `F6`: tablodan araçlara, formül çubuğuna ve sayfalara, sonra geri

## Fareyle

Hücreleri seçmek için üzerlerinden sürükleyin. Toplamları pencerenin altında yazar. Devamını
getirmek için seçili hücrelerin köşesindeki küçük kareyi sürükleyin: `1` ve `2`, 3, 4, 5 diye sürer,
bir formül kopyalanır, bir tarih gün gün ilerler. Seçili olanı taşımak için kenarından sürükleyin.

Bir sütunu genişletmek için üstteki iki harfin arasındaki çizgiyi sürükleyin. Oraya iki tıklama,
sütunu gerektiği kadar geniş yapar.

## Sıralama ve filtreler

“Veri” menüsü bir tabloyu bulunduğunuz sütuna göre, “Sırala…” ile en çok üç sütuna göre sıralar.
“Filtre” her sütuna bir düğme koyar. Düğmenin listesi hangi satırların gösterileceğini belirler;
ötekiler yalnızca gizlenir: “Bütün satırları göster” onları geri getirir. İlk satırda `Alt+Down` bu
listeyi açar. Başka hücrelerde ise sütunda zaten bulunan metinleri önerir.

“Görünüm” menüsündeki “Satır ve sütunları görünür tut”, bulunduğunuz hücrenin üstündekileri ve
yanındakileri yerinde tutar; böylece aşağı indiğinizde sütunların adları görünür kalır.

## Koşullu biçimlendirme

Hücreler içlerindekine göre renk alabilir: örneğin sıfırın altındaki her şey kırmızı ya da en büyük
on değer yeşil olur. Hücreleri seçin, sonra “Biçim” menüsünde “Koşullu biçimlendirme” altındaki
“Yeni…” seçeneğine tıklayın. Biçimlendirmenin ne zaman geçerli olacağını ve hücrelerin o zaman nasıl
görüneceğini orada söylersiniz. Bir değer değişince rengi de değişir. Aynı menüde şunlar da vardır:

- “Küçükten büyüğe değişen renkler”: küçük değerler bir renk, büyükler başka bir renk, aradakiler de
  ikisinin arasında bir renk alır
- “Değere göre uzayan çubuklar”: her hücrede bir çubuk
- “Küçük resimler”: değerin ne kadar büyük olduğunu gösteren ok, trafik ışığı ya da bayrak

Bir formülle bu, başka bir hücreye de bağlı olabilir. `A2` ile `D9` arasındaki hücreler için
`=$C2>100`, `C` sütunundaki hücresi 100’den büyük olan satırları baştan sona renklendirir. Formül ilk
hücre içindir; ötekiler, formül kopyalandığında olduğu gibi, kendi yanlarındaki hücreleri kullanır.

“Bu sayfadakilerin tümü…” hepsini listeler; onları orada değiştirebilir ya da kaldırabilirsiniz. Bir
hücre için ikisi birden geçerliyse önce üstteki uygulanır; “Yukarı taşı” ve “Aşağı taşı” sıralarını
değiştirir.

## Yazdırma

“Dosya” menüsündeki “Sayfa…” kâğıdı, her sayfanın üstünde ve altında duranları ve her sayfada
yinelenen satırları içerir. Oradaki “Sayfa sayısına sığdır”, geniş bir tabloyu tek sayfaya sığacak
kadar küçültür. Bir çalışma sayfasının yalnızca bir bölümü de [yazdırılabilir](print.md): önce
hücreleri seçin, sonra “Yalnızca seçili hücreler” deyin.

## Başka programların dosyaları

Başka programlar bunun yapamadığı şeyleri yapabilir, örneğin grafikler. Bir dosyada bunlardan varsa
tablonun üstündeki bir satır onları adıyla söyler. Siz dosyayı kaydedene kadar hepsi hâlâ içindedir.

Bir şey kaybolacaksa pencere kaydetmeden önce ne olduğunu söyler. O zaman başka bir adla kaydedin;
ilk dosya olduğu gibi kalır. Bir `.csv` dosyası yalnızca tek bir sayfayı ve yalnızca hücrelerin
gösterdiklerini saklar; formülleri ve renkleri saklamaz.

Bir `.csv` dosyası yanlış görünüyorsa “Dosya” menüsünde “Metin dosyasının biçimi…” seçin. Sütunların
arasında ne durduğunu ve dosyanın hangi karakterleri kullandığını orada söylersiniz.

## Açması güvenli

Bir hesap tablosu herkesten gelebilir. İçindeki makrolar hiçbir zaman çalıştırılmaz, bir formül
program başlatamaz ve internetten bir şey alamaz, bir `.csv` dosyasındaki formül de metin olarak
kalır. Bir bağlantı ancak adresini gösteren bir sorudan sonra açılır.

## Bir çökmeden sonra

Kaydetmedikleriniz birkaç saniyede bir saklanır. Program ya da bilgisayar durursa programı bir
dahaki açışınızda tablo yine oradadır. Saklamak istiyorsanız o zaman kaydedin.

## Henüz yapamadıkları

Grafik çizmez, resim göstermez ve özet tabloları yoktur. Hücrelere neyin yazılabileceğine ilişkin
kuralları tanımaz. 2007 öncesinden hesap tabloları (`.xls`) ve parolalı olanlar açılamaz.
