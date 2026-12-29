<!-- Translated from English page 4783ea64. -->

# Ayarlar

Renkler, boyut, klavye, saat, ses, ağ ve kişiler tek bir penceredir; program listesinde adı Ayarlar’dır.

Değiştirdikleriniz hemen ve yalnızca sizin için geçerli olur. Ağ, saat, güvenlik duvarı ve kişi listesi bilgisayara aittir, bu yüzden program orada
parolanızı sorar.

- **Her şey çok küçük**: “Görünüm” sayfası her şeyi üç katına kadar büyütür.
- **Görmesi, duyması ya da basması zor**: “Erişilebilirlik” sayfası. Bakınız:
  [Görme, işitme ve eller](access.md).
- **Yanlış dil**: “Dil” sayfası. Masaüstü hemen değişir, bir program yeniden başlatıldığında.
- **Açık ya da koyu**, arka plan için bir renk ya da resim: yine “Görünüm”.
- **Yanlış harfler çıkıyor**: “Klavye” sayfasında 118 klavyelik bir liste vardır. Bakınız:
  [Diller ve klavyeler](languages.md).
- **Saat birkaç saat yanlış**: “Tarih ve saat” sayfasında yerinizi seçin. Zamanın kendisi yanlışsa aynı sayfadaki “Tarihi ve
  saati ayarla…” onu ayarlar. Ağ varsa buna gerek yoktur: orada sunucular saatin kaç olduğunu söyler.
- **Bilgisayara başka bir ad**: “Bu bilgisayar” sayfası. Ağdaki başkaları onu bu adla bulur.
- **Burada başka bir bilgisayardan çalışmak**: “Uzaktan oturum açma” sayfası.
- **Buradaki bir programa başkaları ulaşacaksa**: “Güvenlik duvarı” sayfası. Bakınız: [Ağ](network.md).
- **Kablosuz bir klavye, fare veya kulaklık**: “Bluetooth” sayfası onu bulur ve bağlar.
- **Ağ yok**: bakınız: [Bir şey ters gittiğinde](trouble.md).
- **Ekran kilitlenir**: parolası olan kişilerde, on dakika hiçbir tuşa basılmayınca. “Görünüm” sayfasında bu henüz
  değiştirilemez: aşağıdaki dosyaya yarım saat için `lock = 30`, hiçbir zaman için `0` yazın.

Bunların hepsi `~/.config/omg/desktop.toml` dosyasındadır; onu bir düzenleyiciyle de değiştirebilirsiniz. Masaüstü bir saniye sonra
bunu görmüştür.
