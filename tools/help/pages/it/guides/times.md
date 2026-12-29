<!-- Translated from English page 13d86247. -->

# Pianificare attività singole o ricorrenti

Il computer può fare qualcosa per Lei all’ora che sceglie, una volta o ripetutamente, anche quando non ha
effettuato l’accesso. Per questo deve essere acceso.

## Una volta

[at](../commands/at.md) prende dei comandi e li esegue più tardi. Scriva questo in un
[terminale](terminal.md), e termini l’elenco dei comandi con `Ctrl+D`:

    at 5pm
    cp -r ~/documents ~/copy

`atq` mostra che cosa è in attesa, e `atrm` lo toglie.

## Ripetutamente

[crontab](../commands/crontab.md) tiene una tabella con una riga per ogni attività. Questo la apre in
un editor:

    crontab -e

Una riga comincia con minuto, ora, giorno, mese e giorno della settimana, e `*` significa «sempre». Segue il
comando:

    30 9 * * mon-fri  sh ~/bin/report.sh
    @daily            sh ~/bin/tidy.sh

Il primo viene eseguito nei giorni feriali alle nove e mezza, e solo se il computer è acceso in quel momento o non
più di tre ore dopo. Il secondo viene eseguito una volta al giorno, e viene recuperato se il computer era
spento.

`crontab --next` dice quando ciascuno comincia la prossima volta, così vede se una riga significa ciò che
desidera.

## Che ne è stato

Sullo schermo non appare nulla. Ciò che i comandi scrivono è in un file con il Suo nome:

    less /var/log/cron/ada.log

Se qualcosa funziona nel terminale e non alla sua ora, può essere un programma che non è in `/bin`, `/usr/bin`,
`/opt/bin` o `~/.local/bin`: scriva il suo percorso completo nella tabella.

## Quando cambia l’ora

Le ore sono quelle dell’orologio del Suo desktop. Un’attività alle due e mezza viene eseguita alle tre nella
notte in cui quell’ora manca, e una volta sola nella notte in cui c’è due volte.
