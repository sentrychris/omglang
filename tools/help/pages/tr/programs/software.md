<!-- Translated from English page 00211888. -->

# Yazılım

Programları bulur, kurar, yeni sürümlerini getirir ve yine kaldırır.

Programlar kaynaklardan gelir. Bir kaynağı birisi yürütür: bir arkadaş, bir okul, bir proje.
OMG OS hiçbiriyle gelmez; bu yüzden yapılacak ilk iş “Kaynak ekle…” düğmesiyle bir tane
eklemektir. Sizin seçtiğiniz bir ad ve size verilen adresi ister.

Kurulu bir program sizin yapabildiğiniz her şeyi yapabilir, dosyalarınızı okumak ve silmek
de buna dahildir. Herkes için kurulmuşsa bu, herkesin dosyaları için geçerlidir. Yalnızca
güvendiğiniz kişilerin kaynaklarını ekleyin. Bir kaynak eklenirken anahtarını görürsünüz:
onu, sahibinin size başka bir yoldan söylediğiyle karşılaştırın.

- Bir program hakkında okumak için ona, sonra “Kur” düğmesine tıklayın
- Soldaki “Kurulu olanlar” neyiniz olduğunu gösterir. Yanındaki sayı kaçının daha yeni bir
  sürümü olduğunu söyler, “Tümünü güncelle” onları getirir
- “Kaldır…” bir programı kaldırır. Onunla yaptıklarınız kalır
- “Herkes için kur…” sistemi değiştirebilenler içindir ve parolayı sorar. O zaman program,
  bilgisayarı kullanan herkeste olur
- `Ctrl+F` arama alanına gider
- `F5` yeni programlar ve sürümler arar

Bir program bilgisayarınızda kaynak kodundan derlenir, bu bir dakika sürebilir. Pencereyi
kapatabilir ya da durdurabilirsiniz: o zaman hiçbir şey değişmemiş olur.

“Kur” ile kurduklarınız yalnızca sizin içindir, ev klasörünüzdeki `.local` klasöründedir.
Herkes için kurulanlar `/opt` içindedir ve onları yalnızca sistemi değiştirebilenler
güncelleyebilir ya da kaldırabilir. İkisi de hemen program listesinde görünür. Terminalde
[omg-pkg](../commands/omg-pkg.md) komutu aynısını yapar.
