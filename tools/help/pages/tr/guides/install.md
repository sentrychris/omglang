<!-- Translated from English page a955b7d9. -->

# Kurulum

OMG OS bir USB bellekten ya da kalıptan bilgisayarın diskine nasıl geçer.

OMG OS diskin tamamını alabilir, o zaman **üzerindeki her şey kaybolur**. Ya da Windows veya
Linux olan bir diskin boş yerini kullanır ve gerisini olduğu gibi bırakır. İkisi de yalnızca
sanal makinelerde denendi, gerçek bir bilgisayarda hiç denenmedi: diski kaybolsa da olacak bir
bilgisayar kullanın ya da önce bütün dosyaların [bir kopyasını alın](files.md).

1. Bilgisayarı bellekten ya da kalıptan başlatın.
2. Program listesinde “OMG OS kurulumu” programını açın ya da terminalde `admin omg-install`
   yazın.
3. Diski seçin. Kullanılamayanların yanında nedeni yazar. Yeterince boş yer varsa üzerindeki
   her şeyin korunup korunmayacağını seçin.
4. Bilgisayara bir ad verin ve nerede olduğunu söyleyin.
5. Dosyalarınızın şifrelenip şifrelenmeyeceğini söyleyin. O zaman diski alıp götüren kimse
   onları okuyamaz ve bilgisayar her başladığında bir parola sorar. **Onu unutursanız dosyalar
   kaybolur.** Bu sonradan değiştirilemez.
6. Son soru hangi disk olduğunu, neyin kaybolacağını ve neyin kalacağını bir kez daha gösterir,
   hangi sözcükleri yazmanız gerektiğini söyler. Bundan önce hiçbir şey yazılmaz.

Sonra yazar, hepsini geri okur ve karşılaştırır. Belleği çıkarın ve yeniden başlatın. Yeni
sistem onu kimin kullandığını sorar.

Diskte sisteme iki kat yer gerekir, çünkü bir [güncelleme](../commands/omg-update.md) çalışan
sistemin yanına konur; ayrıca yaklaşık 150 MB daha gerekir. BIOS’lu ve UEFI’li bilgisayarlar
onu başlatabilir, ama Secure Boot açıkken olmaz: o, bilgisayarın kurulum ekranında kapatılır.

## Windows ya da Linux’un yanına

Bilgisayar UEFI ile başlamalı ve diskte hiçbir bölüme ait olmayan 1 GB ya da daha çok yer
olmalı. Bundan önce:

- **Dosyalarınızı kopyalayın**, başka bir yere. Bir diskin tablosundaki bir hata onun tamamını
  okunmaz yapar
- **Yer açın**: Windows’ta diskleri yöneten program bir bölümü küçültebilir. Boşalan yeri
  olduğu gibi bırakın
- **Kurtarma anahtarını hazır tutun**, Windows diskini şifreliyorsa (BitLocker). Sonradan onu
  sorabilir
- **Windows’u tamamen kapatın**: bunu yaparken Shift tuşunu basılı tutun. Yoksa yalnızca uyur
  ve dosyaları hâlâ açıktır

Bilgisayar başlarken OMG OS beş saniye boyunca öteki sistemleri gösterir, bir rakam da onlardan
birini başlatır. Masaüstü de, kapatıldığı yerde, bilgisayarı onlarla yeniden başlatabilir.
Sırayı [omg-start](../commands/omg-start.md) değiştirir.

## Kurulu bir sistem artık başlamıyor

Bellekten başlatın, “OMG OS kurulumu” programını açın, diski ve “Üzerindeki sistemi onar”
düğmesini seçin. Bu, bellekteki sistemi disktekinin yanına koyar. `/home` ve `/etc` içindeki
her şey kalır. Bellekteki daha yeni bir sürüm de diske aynı yolla geçer.

Pencere bunun yerine dosyalarının bozuk olduğunu söylüyorsa sistem onarılamaz ve “Devam” diski
siler. Hâlâ başlıyor mu? O zaman önce orada başka bir belleğe [yedek](../programs/backup.md)
alın: hangi dosyaların kaydedilemediğini söyler. Ardından OMG OS’u yeniden kurun ve
dosyalarınızı yedekten geri alın.

Terminalde neler yapılabileceğini [omg-install](../commands/omg-install.md) söyler.
