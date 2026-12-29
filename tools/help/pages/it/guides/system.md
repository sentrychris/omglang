<!-- Translated from English page 413bdeec. -->

# Che cosa sta dove

Le cartelle del sistema, i servizi in funzione, e dove leggere che cosa è successo.

- `/home`: una cartella per ogni persona
- `/bin`: i programmi del sistema
- `/usr/share`: ciò di cui hanno bisogno: caratteri, immagini, questo aiuto
- `/opt`: programmi che qualcuno ha installato
- `/etc`: le impostazioni del computer: il suo nome, i suoi utenti, la sua rete
- `/var/log`: ciò che i servizi hanno annotato
- `/media`: chiavette e schede di memoria
- `/tmp`: per un momento; è vuota dopo ogni avvio
- `/proc`, `/dev`: non sul disco: ciò che il sistema dice di sé, e i dispositivi

Un [aggiornamento](../commands/omg-update.md) sostituisce `/bin` e `/usr`. `/home`, `/etc`, `/opt` e `/var` restano.

## Servizi

Un servizio è un programma che lavora senza finestra, come quello per l’audio.
[service](../commands/service.md) li elenca:

    service
    service log sound
    admin service restart sound

Ognuno è un piccolo file come `/usr/lib/services/sound.toml`. I Suoi sono in
`/etc/services`:

    run = ["/home/ada/clock"]
    user = "ada"

Quello in `/etc` conta prima di quello in `/usr`, riga per riga.

## Che cosa succede

- [Registri](../programs/logs.md) mostra ciò che hanno scritto i servizi e il kernel, con un segno per
  gli errori
- [Monitor di sistema](../programs/monitor.md) mostra che cosa è in funzione e quanto consuma
- [ps](../commands/ps.md), [top](../commands/top.md), [free](../commands/free.md), [df](../commands/df.md) e [dmesg](../commands/dmesg.md) lo fanno nel
  terminale
