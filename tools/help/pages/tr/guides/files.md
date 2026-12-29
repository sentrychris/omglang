<!-- Translated from English page 037999ab. -->

# Dosyalar ve klasörler

Yaptıklarınız ev klasörünüzdedir, Dosyalar programı da onu gösterir.

Herkesin bir ev klasörü vardır: `/home/ada` Ada’nındır ve başka kimse içine bakamaz. Terminalde onun yerine `~` yazılır. Yeni
metinler, ekran resimleri ve açtığınız arşivler de oradadır.

- **Bir şey bulmak**: [Dosyalar](../programs/files.md) programında `Ctrl+F`, açık klasördeki ve altındaki bütün klasörlerdeki
  adları arar. Görünüm menüsündeki “Dosyaların içinde de ara” metinleri içindekilere göre arar.
- **Bir şeyi geri almak**: attıklarınız, siz boşaltana dek çöp kutusundadır, Dosyalar’da solda. Dışarı sürükleyin ya da sağ
  düğmeyle “Yerine geri koy” seçeneğini seçin. `Ctrl+Z` yaptığınız son şeyi geri alır.
- **Başka bir program seçmek**, bir dosya türü için: sağ düğme, “Birlikte aç”, “Başka bir program” ve “Bu tür dosyalar için hep
  bunu kullan”.
- **Bir arşivi açmak** (`.zip`, `.tar.gz` ve başkaları): üzerine iki tıklama ya da “Buraya çıkar”. “Sıkıştır” bir arşiv
  oluşturur.
- **Yer açmak**: [Disk alanı](../programs/space.md) en çok yeri neyin kapladığını gösterir. Çöp kutusundakiler, kutu
  boşaltılana dek yer kaplar.

## USB bellekler

Bir USB bellek takıldıktan bir an sonra görünür: Dosyalar onu solda gösterir, dosyaları
`/media` içindedir. Çıkarmadan önce orada adına sağ düğmeyle tıklayın ve “Çıkar” komutunu
seçin: bir ileti her şeyin ne zaman yazıldığını söyler.

Belleklerde ve bellek kartlarında FAT32 ya da exFAT vardır; bunlar hem okunur hem yazılır. Windows
(NTFS) ve Linux (ext4, btrfs, XFS) dosyaları yalnızca okunabilir. Windows dosyaları, “Çıkar” ile aynı
menüdeki “Değişikliklere izin ver...” seçildikten sonra değiştirilebilir. Bellek şifreliyse masaüstü
parolasını sorar.

[USB bellekler](../programs/sticks.md) programı bir belleği siler ve şifreler.

## Kameralar ve telefonlar

Aygıtı bir USB kablosuyla takın ve çıkan iletide "İçindeki dosyaları göster" seçeneğini ya da Dosyalar
programında soldaki adını seçin. Telefonun kilidi açık olmalıdır ve kablonun ne için olduğunu sorar:
telefonunuz ona ne ad verirse versin dosya aktarımını seçin. Resimlerinizi oradan, diğer dosyalar gibi
kendi klasörünüze kopyalayın.

Çoğu kameranın ve telefonun resimleri `DCIM` klasöründedir. Telefonlara dosya da konabilir, çoğu
kameraya konamaz. Bir telefona bir şey kopyaladıysanız çıkarmadan önce adının menüsünden "Çıkar"
seçeneğini seçin.

Bu aygıtlarda çöp kutusu yoktur: program orada bir şeyi kalıcı olarak silmeden önce sorar.

## Yedekler

Bir disk bozulabilir, bir bilgisayar çalınabilir. [Yedekler](../programs/backup.md) programı
dosyalarınızın eski sürümlerini bir bellekte saklar, bellek her takıldığında kendiliğinden de,
ve tek tek dosyaları geri getirir.

## Gizli dosyalar

Noktayla başlayan adlar gösterilmez. Programlar ayarlarını bunlarda tutar, çoğunu `~/.config` içinde. `Ctrl+H` onları gösterir.

## Terminalde

[ls](../commands/ls.md) bir klasörde ne olduğunu gösterir, [cp](../commands/cp.md) kopyalar, [mv](../commands/mv.md) taşır ve
adlandırır, [find](../commands/find.md) dosyaları, [grep](../commands/grep.md) içlerindeki sözcükleri arar.
[rm](../commands/rm.md) hemen siler: çöp kutusunu bilmez.
