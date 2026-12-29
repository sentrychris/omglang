<!-- Translated from English page 4c6983a3. -->

# Ağ klasörleri

Başka bilgisayarların klasörlerini açar: Windows'un, bir NAS'ın ve SSH'li bilgisayarların.

Ağınızda başkaları için klasörü olan bilgisayarları listeler. Birine iki kez tıklamak klasörlerini gösterir, bir klasöre iki
kez tıklamak onu açar. Sonra onu [dosya yöneticisi](files.md) gösterir ve her program orada dosya açıp kaydedebilir. Dosya
yöneticisinde solda durur; onun “Git” menüsündeki “Ağ klasörleri…” bu pencereyi açar.

- Listede olmayan bir bilgisayar adresiyle açılabilir, örneğin `smb://nas/photos` ya da `sftp://ada@nas/srv/music`
- SSH'li bir bilgisayar ilk seferinde anahtarını gösterir. Onu bilgisayarın kendisinin gösterdiğiyle karşılaştırın. Size
  yalnızca bir kez sorulur
- “Konuk olarak”: öbür bilgisayar izin veriyorsa adsız
- “Listeden çıkar”: daha önce açtığınız bir adresi unutur

Parolanız hiçbir yerde saklanmaz: bu pencere kapandıktan sonra bir sonraki klasör için yeniden sorulur. Oturumu
kapattığınızda bütün klasörler kapanır.

## Bir şey çalışmadığında

- **Kimse bulunamadı**: birçok bilgisayar orada olduğunu söylemez. Adresi deneyin
- **Ad ya da parola doğru değil**: önemli olan öbür bilgisayardaki adınızdır. Windows'ta bu çoğu zaman oradaki hesabınızın
  e-posta adresidir
- **Yalnızca eski SMB 1'i biliyor**: o yol güvenli değildir ve burada sunulmaz. Çoğu zaman öbür bilgisayarın ayarlarında daha
  yenisi seçilebilir
- **Artık yanıt vermiyor**: programlar birkaç saniye sonra bir hata alır. Bilgisayar geri gelince klasör yeniden çalışır

Buradan henüz klasör paylaşılamaz. SSH ile başka bilgisayarlar sizinkilere ulaşabilir: bakınız
[sshd](../commands/sshd.md). Terminalde [omg-folder](../commands/omg-folder.md) vardır.
