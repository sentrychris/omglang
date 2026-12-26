<!-- Translated from English page 6cd4b5ca. -->

# USB bellekler

Takılı USB bellekleri açar, çıkarır, siler ve şifreler.

Listeden birini seçin ve altındaki düğmelerden birine basın:

- **Dosyaları göster**: belleği [Dosyalar](files.md) programında açar
- **Çıkar**: her şeyi yazar ve belleğin ne zaman çıkarılabileceğini ya da bir programın onu
  hâlâ kullandığını söyler
- **Aç…**: şifreli bir bellek için, parolasından sonra. Onu Windows şifrelediyse (BitLocker)
  kurtarma anahtarı da açar, dosyaları ise yalnızca okunabilir
- **Parola…**: şifreli bir belleğe başka bir parola verir
- **Sil…**: belleği yeni gibi yapar. **Üzerindeki her şey kaybolur.** Bir ad ve biçim sorar

Biçim FAT32 ya da exFAT olur. FAT32’yi her aygıt okur, ama bir dosya en çok 4 GB olabilir.
exFAT her boyda dosya alır, eski aygıtlar ise onu tanımaz.

“Bir parolayla şifrele” seçilirse parolayı bilmeyen hiç kimse belleği okuyamaz. OMG OS ve Linux
onu açabilir, Windows açamaz. **Parolayı unutursanız dosyalar kaybolur.**

Silmek eski dosyaları değil, yalnızca nerede olduklarını söyleyen bilgiyi kaldırır. Bellek daha
önce şifreli değilse, doğru araçları olan biri onları bulabilir.

Terminalde aynı işi [omg-sticks](../commands/omg-sticks.md) yapar.
