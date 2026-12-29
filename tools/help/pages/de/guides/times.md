<!-- Translated from English page 13d86247. -->

# Einmalige und wiederkehrende Aufgaben planen

Der Computer kann zu einer Zeit, die Sie wählen, etwas für Sie tun, einmal oder immer wieder, auch
wenn Sie nicht angemeldet sind. Dafür muss er an sein.

## Einmal

[at](../commands/at.md) nimmt Befehle entgegen und führt sie später aus. Tippen Sie dies in ein
[Terminal](terminal.md), und beenden Sie die Liste der Befehle mit `Ctrl+D`:

    at 5pm
    cp -r ~/documents ~/copy

`atq` zeigt, was wartet, und `atrm` nimmt es wieder weg.

## Immer wieder

[crontab](../commands/crontab.md) führt eine Tabelle mit einer Zeile für jede Aufgabe. Dies öffnet
sie in einem Editor:

    crontab -e

Eine Zeile beginnt mit Minute, Stunde, Tag, Monat und Wochentag, und `*` heißt „immer“. Dann folgt
der Befehl:

    30 9 * * mon-fri  sh ~/bin/report.sh
    @daily            sh ~/bin/tidy.sh

Der erste wird an Werktagen um halb zehn ausgeführt, und nur, wenn der Computer dann oder höchstens drei
Stunden später an ist. Der zweite wird einmal am Tag ausgeführt, und er wird nachgeholt, wenn der
Computer aus war.

`crontab --next` sagt, wann jeder als Nächstes beginnt. So sehen Sie, ob eine Zeile bedeutet, was
Sie wollen.

## Was daraus geworden ist

Auf dem Bildschirm erscheint nichts. Was die Befehle schreiben, steht in einer Datei mit Ihrem Namen:

    less /var/log/cron/ada.log

Wenn etwas im Terminal funktioniert und zu seiner Zeit nicht, ist es vielleicht ein Programm, das nicht
in `/bin`, `/usr/bin`, `/opt/bin` oder `~/.local/bin` liegt: Schreiben Sie seinen ganzen Pfad in die Tabelle.

## Wenn die Uhren umgestellt werden

Gemeint sind die Zeiten der Uhr auf Ihrem Schreibtisch. Eine Aufgabe um halb drei kommt in der Nacht, in
der diese Stunde ausfällt, um drei Uhr, und in der Nacht, in der es sie zweimal gibt, nur einmal.
