<!-- Translated from English page 413bdeec. -->

# Wat waar is

De mappen van het systeem, de diensten die draaien, en waar u leest wat er is gebeurd.

- `/home`: een map voor ieder mens
- `/bin`: de programma’s van het systeem
- `/usr/share`: wat ze nodig hebben: lettertypen, afbeeldingen, deze hulp
- `/opt`: programma’s die iemand heeft geïnstalleerd
- `/etc`: de instellingen van de computer: zijn naam, zijn gebruikers, zijn netwerk
- `/var/log`: wat de diensten hebben opgeschreven
- `/media`: sticks en geheugenkaarten
- `/tmp`: voor even; na elke start is hij leeg
- `/proc`, `/dev`: niet op de schijf: wat het systeem over zichzelf zegt, en de apparaten

Een [update](../commands/omg-update.md) vervangt `/bin` en `/usr`. `/home`, `/etc`, `/opt` en `/var` blijven.

## Diensten

Een dienst is een programma dat zonder venster werkt, zoals dat voor het geluid.
[service](../commands/service.md) somt ze op:

    service
    service log sound
    admin service restart sound

Elke dienst is een klein bestand zoals `/usr/lib/services/sound.toml`. Uw eigen diensten staan in
`/etc/services`:

    run = ["/home/ada/clock"]
    user = "ada"

Dat in `/etc` gaat voor dat in `/usr`, regel voor regel.

## Wat er gebeurt

- [Logboeken](../programs/logs.md) toont wat diensten en de kernel hebben geschreven, met een teken voor
  fouten
- [Systeemmonitor](../programs/monitor.md) toont wat er draait, en wat het verbruikt
- [ps](../commands/ps.md), [top](../commands/top.md), [free](../commands/free.md), [df](../commands/df.md) en [dmesg](../commands/dmesg.md) doen dat in de
  terminal
