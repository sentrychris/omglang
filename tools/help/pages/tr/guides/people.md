<!-- Translated from English page 87373059. -->

# Kişiler ve parolalar

Bilgisayarı birkaç kişi kullanabilir; her birinin kendi dosyaları, ayarları ve programları
olur.

İlk kişi, sistem ilk kez açıldığında eklenir. O kişi sistemi değiştirebilir. Başkaları
[ayarların](../programs/settings.md) “Kişiler” sayfasında eklenir; sistemi başka kimin
değiştirebileceği de orada söylenir.

- İzin vermedikleri sürece kimse ötekilerin dosyalarını okuyamaz: bkz.
  [chmod](../commands/chmod.md).
- Parolanız aynı sayfada ya da [passwd](../commands/passwd.md) ile değiştirilir.
- Parolası olmayan tek kişinin bulunduğu bir bilgisayar sormadan açılır.
- Logolu tuş ve `L` ekranı kilitler. Parolanız varsa ekran on dakika sonra kendiliğinden
  kilitlenir.

## Bütün sistem için

Sistemi kurmak, hizmetler ve başkalarının dosyaları, günlük işte olduğundan daha fazla yetki
ister. O zaman programlar **sizin** parolanızı sorar ve parola yalnızca o bir kez için
geçerlidir. Terminalde bunu [admin](../commands/admin.md) komutu yapar:

    admin service restart sound

Parolanızı yalnızca az önce onu gerektiren bir şey istediyseniz yazın.

## Unutulan bir parola

Sistemi değiştirebilen biri “Kişiler” sayfasında size yenisini verebilir. Başka kimse yoksa
diskteki dosyalara ancak başka bir sistemden ulaşılabilir: oturum açma ekranından parolayı
atlatmanın bir yolu yoktur.
