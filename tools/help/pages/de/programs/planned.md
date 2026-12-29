<!-- Translated from English page 24c44ea6. -->

# Geplante Aufgaben

Erinnert Sie an etwas oder erledigt etwas zu einer Zeit, die Sie wählen: einmal oder immer
wieder.

- „Hinzufügen …“ fragt, was und wann. Eine Erinnerung erscheint auf dem Desktop und bleibt, bis Sie
  sie schließen. Ein Befehl ist das, was Sie in einem [Terminal](../guides/terminal.md) tippen
  würden
- „Ändern …“ oder zwei Klicks: ein anderer Text oder eine andere Zeit
- „Ausschalten“: Die Aufgabe bleibt in der Liste und wird nicht erledigt, bis Sie sie wieder
  einschalten
- „Jetzt erledigen“ probiert sie aus. Zu ihrer Zeit wird sie trotzdem erledigt
- `F5`: sieht noch einmal nach. Das geschieht auch von selbst alle paar Sekunden

Der Computer muss eingeschaltet sein. Was erledigt werden sollte, während er aus war, wird
innerhalb von drei Stunden nachgeholt. Was „Einmal“ oder „Einmal am Tag, egal wann“ erledigt
wird, wird auch viel später nachgeholt. Wenn Sie nicht angemeldet sind, wartet eine
Erinnerung, bis Sie es sind.

## Zuletzt erledigt

Was aus den Aufgaben geworden ist. Wählen Sie eine, um zu sehen, was sie geschrieben hat. Ein
Befehl, der im Terminal funktioniert und hier nicht, braucht oft seinen ganzen Pfad, etwa
`~/bin/report.sh`. Ein Fenster kann er nicht öffnen.

## Dasselbe im Terminal

Was immer wieder erledigt wird, ist eine Zeile in der Tabelle von
[crontab](../commands/crontab.md), und was einmal erledigt wird, ist ein Auftrag von
[at](../commands/at.md). Das Fenster zeigt sie alle, egal wer sie geschrieben hat. In der
Tabelle ist ein Kommentar über einer Zeile ihr Name, und eine Zeile, die mit `#` beginnt, ist
ausgeschaltet. Mehr steht in [Dinge zu bestimmten Zeiten](../guides/times.md).
