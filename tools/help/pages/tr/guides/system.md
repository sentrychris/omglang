<!-- Translated from English page 413bdeec. -->

# Ne nerede

Sistemin klasörleri, çalışan hizmetler ve ne olduğunun nerede okunacağı.

- `/home`: her insan için bir klasör
- `/bin`: sistemin programları
- `/usr/share`: onların ihtiyaç duydukları: yazı tipleri, resimler, bu yardım
- `/opt`: insanların yüklediği programlar
- `/etc`: bilgisayarın ayarları: adı, kullanıcıları, ağı
- `/var/log`: hizmetlerin not ettikleri
- `/media`: USB bellekler ve hafıza kartları
- `/tmp`: kısa bir süre için; her başlangıçtan sonra boştur
- `/proc`, `/dev`: diskte değil: sistemin kendisi hakkında söyledikleri ve aygıtlar

Bir [güncelleme](../commands/omg-update.md) `/bin` ve `/usr` klasörlerini değiştirir. `/home`, `/etc`, `/opt` ve `/var` kalır.

## Hizmetler

Hizmet, penceresi olmadan çalışan bir programdır, örneğin ses için olanı.
[service](../commands/service.md) onları listeler:

    service
    service log sound
    admin service restart sound

Her biri `/usr/lib/services/sound.toml` gibi küçük bir dosyadır. Sizinkiler
`/etc/services` içindedir:

    run = ["/home/ada/clock"]
    user = "ada"

Satır satır, `/etc` içindeki `/usr` içindekinden önce gelir.

## Neler oluyor

- [Günlükler](../programs/logs.md) hizmetlerin ve çekirdeğin yazdıklarını, hatalar için bir işaretle
  gösterir
- [Sistem izleyicisi](../programs/monitor.md) neyin çalıştığını ve ne kadar harcadığını gösterir
- [ps](../commands/ps.md), [top](../commands/top.md), [free](../commands/free.md), [df](../commands/df.md) ve [dmesg](../commands/dmesg.md) bunu terminalde
  yapar
