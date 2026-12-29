<!-- Translated from English page 13d86247. -->

# Eenmalige of terugkerende taken plannen

De computer kan iets voor u doen op een tijd die u kiest, één keer of steeds weer, ook als u niet bent
aangemeld. Daarvoor moet hij aan staan.

## Eén keer

[at](../commands/at.md) neemt opdrachten aan en voert ze later uit. Typ dit in een
[terminal](terminal.md), en sluit de lijst met opdrachten af met `Ctrl+D`:

    at 5pm
    cp -r ~/documents ~/copy

`atq` toont wat er wacht, en `atrm` haalt het weer weg.

## Steeds weer

[crontab](../commands/crontab.md) houdt een tabel bij met een regel voor elke taak. Dit opent die in
een editor:

    crontab -e

Een regel begint met minuut, uur, dag, maand en weekdag, en `*` betekent ‘altijd’. Daarna komt de
opdracht:

    30 9 * * mon-fri  sh ~/bin/report.sh
    @daily            sh ~/bin/tidy.sh

De eerste wordt op werkdagen om half tien uitgevoerd, en alleen als de computer dan aan staat of niet meer dan drie
uur later. De tweede wordt één keer per dag uitgevoerd, en wordt ingehaald als de computer uit stond.

`crontab --next` zegt wanneer elk van beide de volgende keer begint, zodat u ziet of een regel betekent wat u
wilt.

## Wat ervan is geworden

Op het scherm verschijnt niets. Wat de opdrachten schrijven, staat in een bestand met uw naam:

    less /var/log/cron/ada.log

Als iets in de terminal werkt en niet op zijn tijd, is het misschien een programma dat niet in `/bin`, `/usr/bin`,
`/opt/bin` of `~/.local/bin` staat: schrijf het hele pad in de tabel.

## Als de klok wordt verzet

De tijden zijn die van de klok op uw bureaublad. Een taak om half drie komt om drie uur in de nacht waarin dat uur
wordt overgeslagen, en maar één keer in de nacht waarin het twee keer voorkomt.
