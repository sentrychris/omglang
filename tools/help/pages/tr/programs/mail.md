<!-- Translated from English page 8109f095. -->

# E-posta

Bir sağlayıcıda ya da kendi sunucunuzda bulunan hesabınızla e-posta okur ve yazar.

## Hesabınız

İlk seferde adınızı, adresinizi ve parolanızı sorar, adrese ait sunucuları arar. Parolayı oraya göndermeden önce
sunucuların adlarını gösterir. Bulamazsa, sağlayıcınız yardım sayfalarında adlarını söyler: “IMAP” ve “SMTP” diye
arayın.

- Birçok sağlayıcı yalnızca bir e-posta programı için oluşturulmuş bir parola, yani bir “uygulama şifresi” ister. Onu
  sağlayıcının sayfasında, parolanızı değiştirdiğiniz yerde oluşturursunuz. Google, Apple, Yahoo ve Fastmail böyle yapar
- Outlook.com ve Hotmail artık kimseyi parolayla içeri almaz, Proton Mail ise yalnızca kendi programıyla alır. Burada
  çalışmazlar
- “Parolayı sakla”: şifrelenmiş olarak saklanır ve siz parolanızla oturum açınca açılır. Bu olmadan her seferinde
  sorulur

“Dosya” menüsünde her hesabın ayarları ve “Başka bir hesap…” bulunur.

Aynı hesaba başka adreslere yazılmış e-postalar da geliyorsa, bu adresleri hesabın ayarlarında “Diğer adresleriniz” alanına
yazın. O zaman yazarken “Kimden” alanında seçilebilirler ve bir yanıt, e-postanın yazıldığı adresten gider. Sağlayıcınızın
buna izin vermesi gerekir.

## Okumak

Solda, okumadığınız e-postaların sayısıyla birlikte klasörler vardır. Seçtiğiniz e-posta listenin altında gösterilir ve bir
saniye sonra okunmuş sayılır.

- `Up`, `Down`: başka bir e-posta; `Enter` onu kendi penceresinde açar
- `Ctrl+J`: sonraki okunmamış
- `Ctrl+M`: okunmadı ya da okundu olarak işaretler
- `Ctrl+D`: yıldız verir ya da yıldızı kaldırır
- `Ctrl+E`: sağlayıcınızda varsa arşive
- `Delete`: çöp kutusuna. Orada silinen bir daha geri gelmez
- `Shift` ya da `Ctrl` ile tıklamak birkaçını seçer. Onları bir klasöre sürükleyebilirsiniz
- `F5`: yeni e-postalara bakar. Kendiliklerinden de gelirler

“Ara”, siz yazarken adları, adresleri ve konuları bulur. `Enter` e-postaların metinlerinde de arar, önce bu bilgisayarda,
sonra sunucuda. Bütün sözcüklerin e-postada bulunması gerekir. Yan yana duran sözcükler tırnak içine yazılır: `"cup of tea"`.

Açtığınız e-postalar ve son 30 günün e-postaları bu bilgisayardadır ve ağ olmadan okunabilir. Bu arada onlarla yaptıklarınız
daha sonra sunucuda da yapılır.

## Yeni e-postaları ayırmak

“Dosya” menüsündeki “Yeni e-postalar için kurallar…” yeni e-postaları klasörlere koyar, okundu olarak işaretler ya da onlara
yıldız verir. Bir kural gönderenden, alıcıdan ya da konudan sözcükler içerir ve uyan ilk kural geçerli olur. “E-posta”
menüsündeki “Bunun gibi e-postaları ayır…”, gösterilen e-postanın göndereniyle bir kural başlatır.

Kurallar e-posta programı çalıştığı sürece işler. Gelen kutusuna geri aldığınız bir e-posta orada kalır.

## Davetler

Davet içeren bir e-posta bunun ne için, ne zaman ve nerede olduğunu gösterir ve “Evet”, “Belki” ya da “Hayır” diye sorar. Yanıtınız
sizi davet edene gönderilir; evet ya da belki derseniz etkinlik takviminizde yer alır. Yanıtınızı daha sonra aynı e-postada
değiştirebilirsiniz. Bir düğmeye basmadığınız sürece hiçbir şey yazılmaz ve onu okuduğunuzu kimse öğrenmez.

Bir şey iptal edildiğinde ya da biri sizin davetinizi yanıtladığında, tek bir düğme takviminizi günceller. E-posta davetin sahibinden
başka birinden geliyorsa, bu düğmelerin üstünde yazar.

## Yazmak

`Ctrl+N` bir e-posta başlatır, `Ctrl+R` gösterileni yanıtlar, `Ctrl+Shift+R` onu alan herkesi yanıtlar, `Ctrl+L` ise iletir. Bir ad
yazarken size kişilerinizden ve e-posta aldığınız ya da yazdığınız insanlardan öneriler gelir: `Down` ve `Enter` birini seçer. “E-posta”
menüsündeki “Göndereni kişilere ekle” birini saklar.

- `Ctrl+Enter`: gönderir. Ağ yoksa bekler ve ağ gelir gelmez gönderilir
- `Ctrl+S`: taslaklarınızla birlikte saklar. Devam etmek için onu orada açın
- “Dosya ekle…”: dosyaları pencereye de sürükleyebilirsiniz
- “Kopyalar…”: onu alacak başkaları. “Gizli kopya” alanındaki adları kimse görmez

Yazdıklarınız siz yazarken kaydedilir. Bilgisayar kapanırsa, programı bir sonraki açışınızda pencere yine oradadır.

Sunucunun reddettiği bir e-posta, nedeniyle birlikte “Gönderilmeyi bekliyor” içinde kalır. Değiştirmek için açın ve yeniden gönderin.

## İmzalı ve şifreli e-postalar

İmzalı bir e-posta kimden geldiğini ve kimsenin onu değiştirmediğini gösterir. Şifreli olanı yalnızca alıcılar okuyabilir;
ötekileri yol üzerinde sunucu işleten herkes okuyabilir. İkisi için de bir anahtar gerekir: “Dosya” menüsünde, adresinizin
altındaki “Anahtarlarınız…” bir anahtar oluşturur ya da bir dosyadan alır. Bu, şirketinizin verdiği bir sertifika (S/MIME) ya
da başka bir programın anahtarı (OpenPGP) olabilir.

- “İmzala”, bir e-posta yazarken: size şifreli yanıt verebilsinler diye anahtarınız da birlikte gider
- “Şifrele”: bunun için alıcıların hepsinin anahtarı gerekir. Anahtar, imzaladıkları bir e-postayla ya da “Dosya” menüsündeki
  “Başkalarının anahtarları…” ile bir dosyadan gelir
- İmzalı bir e-postanın üstünde kimin imzaladığı ya da neyin yanlış olduğu yazar. “Ayrıntılar…” daha fazlasını söyler
- Herkes istediği adla anahtar oluşturabilir. Emin olmak için sahibine numarayı örneğin telefonla sorun ve karşılaştırın:
  “Numarayı karşılaştır…”
- “Kopyasını kaydet…”, anahtarlarınızın yanında: anahtarınız olmadan sizin için şifrelenen e-postaları kimse okuyamaz, siz de
  okuyamazsınız

Başkaları kimin kime ne zaman yazdığını yine görebilir. “Ara”, şifreli e-postaların içinde yazanları bulmaz.

## Gösterilmeyenler

- E-postanın içinde olmayan resimler hiçbir zaman alınmaz: gönderen onu ne zaman ve nerede okuduğunuzu görürdü
- Bir e-postadaki hiçbir şey çalıştırılmaz; sayfa gibi tasarlanmış olanı başka hiçbir şey yapamayan bir süreç çizer
- Bir bağlantı nereye götürdüğünü söyler ve tarayıcıyı açmadan önce sorar. Metindeki ad sayfanınkinden başka olabilir: sorudakini
  okuyun
- Program olabilecek bir dosya buradan açılmaz. Kimin neden gönderdiğini biliyorsanız kaydedebilirsiniz
- Yolda değiştirilmiş şifreli bir e-posta gösterilmez; sizde olmayan bir anahtar için olan da gösterilmez. Onun yerine bu
  söylenir

## Güvenli mi?

Sunucularınıza gidenler şifrelidir ve bir sunucu kim olduğunu göstermek zorundadır. Gösteremezse size sorulur. Yalnızca o sunucuyu kendiniz
işletiyorsanız ya da işleten kişi size aynı sayıları söylediyse devam edin.

Ama bu program ve şifrelemesi OMG’nin bir parçası olarak yapıldı ve projenin dışından kimse onları incelemedi. Ne pahasına olursa olsun
gizli kalması gereken şeyler için kullanmayın.

Terminalde [mail](../commands/mail.md) komutu vardır.
