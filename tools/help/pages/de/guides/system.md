<!-- Translated from English page 413bdeec. -->

# Was wo ist

Die Ordner des Systems, die Dienste, die laufen, und wo zu lesen ist, was geschehen ist.

- `/home`: ein Ordner für jeden Menschen
- `/bin`: die Programme des Systems
- `/usr/share`: was sie brauchen: Schriften, Bilder, diese Hilfe
- `/opt`: Programme, die jemand installiert hat
- `/etc`: die Einstellungen des Computers: sein Name, seine Benutzer, sein Netzwerk
- `/var/log`: was die Dienste aufgeschrieben haben
- `/media`: Sticks und Speicherkarten
- `/tmp`: für den Augenblick; nach jedem Start ist es leer
- `/proc`, `/dev`: nicht auf der Platte: was das System über sich sagt, und die Geräte

Eine [Aktualisierung](../commands/omg-update.md) ersetzt `/bin` und `/usr`. `/home`, `/etc`, `/opt` und `/var` bleiben.

## Dienste

Ein Dienst ist ein Programm, das ohne Fenster arbeitet, etwa das für den Ton.
[service](../commands/service.md) zählt sie auf:

    service
    service log sound
    admin service restart sound

Jeder ist eine kleine Datei wie `/usr/lib/services/sound.toml`. Ihre eigenen stehen in
`/etc/services`:

    run = ["/home/ada/clock"]
    user = "ada"

Die in `/etc` gilt vor der in `/usr`, Zeile für Zeile.

## Was geschieht

- [Protokolle](../programs/logs.md) zeigt, was Dienste und der Kernel geschrieben haben, mit einem
  Zeichen für Fehler
- [Systemmonitor](../programs/monitor.md) zeigt, was läuft und was es verbraucht
- [ps](../commands/ps.md), [top](../commands/top.md), [free](../commands/free.md), [df](../commands/df.md) und [dmesg](../commands/dmesg.md) tun das im
  Terminal
