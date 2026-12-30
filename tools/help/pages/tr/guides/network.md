<!-- Translated from English page 1267be56. -->

# Ağ

Bilgisayarın ağa nasıl bağlandığı ve onu kimin arayabileceği.

Yönlendiriciye giden bir kabloyla yapılacak bir şey yoktur: yönlendirici bilgisayara bir adres verir. Kablo yoksa, OMG OS’in tanıdığı
kartlar ve bağdaştırıcılarla Wi-Fi vardır.

- [Ayarların](../programs/settings.md) “Ağ” sayfası bilgisayarın nasıl bağlı olduğunu gösterir. Biri size söylediyse ona orada elle de bir
  adres verirsiniz.
- [Web tarayıcısı](../programs/browser.md) sayfaları açar.
- Çalışmadığında [Bir şey ters gittiğinde](trouble.md) sayfasına bakın.

## Kablosuz ağlar

OMG OS’in tanıdığı bir Wi-Fi kartı ya da bağdaştırıcısı varsa çubukta bir işaret bulunur. Ona tıklamak buradaki ağları listeler; sizinkini seçin,
parolasını yazın, bilgisayar bundan sonra ona kendiliğinden bağlanır. “Unut” ağı ve parolayı unutturur. Ayarların “Ağ” sayfasında aynı liste vardır,
terminalde ise bu [omg-wifi](../commands/omg-wifi.md) komutudur.

- Bilgisayar şimdilik iki tür tanır: 10. ile 14. nesil arası Intel işlemcili dizüstülerin içindeki Intel Wireless-AC 9461, 9462 ve 9560, AX101,
  AX201 ve AX211 ile her bilgisayardaki AX200 ve AX210, bir de MT7601U yongalı USB
  bağdaştırıcıları. **Gerçek bir 9461 şimdiye kadar tek bir ağa bağlandı**, bir telefonun erişim noktasına; USB bağdaştırıcısını kimse denemedi. Lütfen
  sizinkiyle nasıl gittiğini bize bildirin.
- İkisi de üreticisinin bir dosyasına ihtiyaç duyar. OMG OS’te bu dosya vardır, yani yapılacak bir şey yoktur.
- Parolalı WPA2 ve WPA3 çalışır, parolasız ağlar da. Herkesin bir adı ve parolası olan şirket ağları henüz çalışmaz, WEP ise hiçbir zaman çalışmayacak: hiçbir
  şeyi korumaz.
- Bilgisayarda kablo da takılıysa kablo kullanılır.

**Parola doğru, ama bilgisayar bağlanamıyor.** “Parolayı göster” kutusunu işaretleyin ve parolaya bakın. Yanındaki “Klavye”, bilgisayarın sizde hangi tuşların
olduğunu sandığını söyler: başka bir klavyede `@`, `"` ve `#` başka yerdedir. Apartmanlarda ve otellerde bazı ağlar yalnızca tanıdıkları aygıtları içeri alır.
Ayarların “Ağ” sayfası, orada uygulamalarına ya da sayfalarına gireceğiniz MAC adresini gösterir.

## Kim arayabilir

Başka bilgisayarlar bununla hiçbir şey başlatamaz: herkes geri çevrilir ve yalnızca aynı ağdan gelen bir ping yanıtlanır. Bu, bir sayfa açmak gibi sizin
başlattığınız şeyler için önemli değildir.

Başkalarının ulaşması gereken bir programın bir kurala ihtiyacı vardır. Bu program, `hello.omg`, her web tarayıcısına bir satırla yanıt verir:

    ;;;omg
    alloc door := tcp_listen("0.0.0.0", 8000)
    loop true {
        alloc caller := tcp_accept(door)
        tcp_write(caller, string_bytes("HTTP/1.0 200 OK\r\n\r\nHello\n"))
        tcp_close(caller)
    }

Onu `omg hello.omg` ile başlatın. Ayarların “Güvenlik duvarı” sayfasında “Ekle…” düğmesi vardır: “Başka bir bağlantı noktası” seçin ve 8000 yazın. İkinci bir
terminalde bu şöyledir:

    admin firewall allow tcp 8000 from network

Evdeki başka bilgisayarlar onu artık `http://ADDRESS:8000` adresinde bulur; adres, ayarların “Ağ” sayfasının gösterdiğidir.

Sayfa kuralları, altında da buradaki bir programa ulaşmak isteyip geri çevrilenleri listeler; komutu [firewall](../commands/firewall.md) adını taşır.
`admin firewall remove 1` ilk kuralı kaldırır.

Bu bilgisayarda başka bir bilgisayardan oturum açmak ya da dosya kopyalamak için ayarların “Uzaktan oturum açma” sayfasında “Başkaları burada oturum
açabilir” seçeneğini açın. Bu, güvenlik duvarını da bunun için açar ve öteki bilgisayarda ne yazılacağını söyler. Ayrıca bkz. [sshd](../commands/sshd.md).
