<!-- Translated from English page 413bdeec. -->

# Co gdzie jest

Foldery systemu, działające usługi i miejsca, w których można przeczytać, co się stało.

- `/home`: folder dla każdej osoby
- `/bin`: programy systemu
- `/usr/share`: to, czego potrzebują: kroje pisma, obrazy, ta pomoc
- `/opt`: programy, które ktoś zainstalował
- `/etc`: ustawienia komputera: jego nazwa, użytkownicy, sieć
- `/var/log`: to, co zapisały usługi
- `/media`: pendrive’y i karty pamięci
- `/tmp`: na chwilę; po każdym uruchomieniu jest pusty
- `/proc`, `/dev`: nie na dysku: to, co system mówi o sobie, i urządzenia

[Aktualizacja](../commands/omg-update.md) zastępuje `/bin` i `/usr`. `/home`, `/etc`, `/opt` i `/var` zostają.

## Usługi

Usługa to program, który pracuje bez okna, na przykład ten od dźwięku.
[service](../commands/service.md) wypisuje je:

    service
    service log sound
    admin service restart sound

Każda to mały plik, taki jak `/usr/lib/services/sound.toml`. Twoje własne są w
`/etc/services`:

    run = ["/home/ada/clock"]
    user = "ada"

Ten w `/etc` ma pierwszeństwo przed tym w `/usr`, wiersz po wierszu.

## Co się dzieje

- [Dzienniki](../programs/logs.md) pokazuje, co napisały usługi i jądro, ze znakiem przy
  błędach
- [Monitor systemu](../programs/monitor.md) pokazuje, co działa i ile zużywa
- [ps](../commands/ps.md), [top](../commands/top.md), [free](../commands/free.md), [df](../commands/df.md) i [dmesg](../commands/dmesg.md) robią to w
  terminalu
