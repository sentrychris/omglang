<!-- Translated from English page aa11021e. -->

# Ayarlar

Renkler, boyut, klavye, saat, ses, ağ ve kişiler tek bir penceredir; program listesinde adı Ayarlar’dır.

Değiştirdikleriniz hemen ve yalnızca sizin için geçerlidir. Ağ ve kişi listesi bilgisayarındır, bu yüzden program orada parolanızı
sorar.

- **Her şey çok küçük**: “Görünüm” sayfası her şeyi üç katına kadar büyütür.
- **Görmesi, duyması ya da basması zor**: “Erişilebilirlik” sayfası. Bakınız:
  [Görme, işitme ve eller](access.md).
- **Yanlış dil**: “Dil” sayfası. Masaüstü hemen değişir, bir program yeniden başlatıldığında.
- **Açık ya da koyu**, arka plan için bir renk ya da resim: yine “Görünüm”.
- **Yanlış harfler çıkıyor**: “Klavye” sayfasında 118 klavyelik bir liste vardır. Bakınız:
  [Diller ve klavyeler](languages.md).
- **Saat birkaç saat yanlış**: “Tarih ve saat” sayfasında yerinizi seçin. Zamanın kendisi yanlışsa terminalde
  `admin date -s "2026-12-25 18:30"` onu ayarlar.
- **Ağ yok**: bakınız: [Bir şey ters gittiğinde](trouble.md).
- **Ekran kilitlenir**: parolası olan kişilerde, on dakika hiçbir tuşa basılmayınca. “Görünüm” sayfasında bu henüz
  değiştirilemez: aşağıdaki dosyaya yarım saat için `lock = 30`, hiçbir zaman için `0` yazın.

Bunların hepsi `~/.config/omg/desktop.toml` dosyasındadır; onu bir düzenleyiciyle de değiştirebilirsiniz. Masaüstü bir saniye sonra
bunu görmüştür.
