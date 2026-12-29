<!-- Translated from English page ab752edb. -->

# OMG Code

Für Programme in OMG und die Projekte, zu denen sie gehören: Es sagt schon beim Schreiben, was
nicht stimmt, baut Programme, führt sie aus und geht sie Zeile für Zeile durch.

„Ordner öffnen …“ im Menü „Datei“ öffnet ein Projekt, „Neues Projekt …“ legt eines an. Links
sind die Dateien. Wie im
[Texteditor](edit.md) ist ein Text, der nicht gespeichert ist, beim nächsten Mal wieder da.

## Beim Schreiben

- `Ctrl+Space`: Namen, die hier passen könnten; `Enter` nimmt einen, und sie kommen auch von selbst
- `Ctrl+I`: was der Name an der Schreibmarke ist; der Zeiger, der auf einem Namen ruht, fragt dasselbe
- `F8`, `Shift+F8`: das nächste Problem, das vorige; `Alt+Enter` bietet an, es zu korrigieren
- `Ctrl+Shift+I`: bringt die Zeilen in Form

Eine rote Linie unter einem Wort ist ein Fehler, eine gelbe etwas, das man sich ansehen sollte.

## Sich zurechtfinden

- `F12`: wo ein Name angelegt wurde, auch mit `Ctrl` und einem Klick; `Alt+Left` geht zurück
- `Shift+F12`: jede Stelle, die ihn verwendet
- `F2`: gibt ihm einen anderen Namen, in allen Dateien auf einmal
- `Ctrl+P`: eine Datei, nach ein paar Buchstaben ihres Namens
- `Ctrl+Shift+O`, `Ctrl+T`: ein Name in dieser Datei, im ganzen Projekt
- `Ctrl+Shift+F`, `Ctrl+Shift+H`: sucht einen Text in allen Dateien, ersetzt ihn dort

## Ausführen

- `F5`: führt das Programm im Debugger aus; `Ctrl+F5` ohne ihn
- `F7`: baut es, als Datei, die für sich allein läuft
- `Shift+F5`: beendet es
- `Ctrl+Shift+U`, `Ctrl+Shift+M`: was es geschrieben hat, alle Probleme

„Terminal“ im Menü „Ansicht“ hat eine Shell im Ordner des Projekts. Oben wählen Sie, welches Programm
ausgeführt wird: das, das Sie gerade ansehen, oder immer dasselbe. „Argumente …“ im Menü „Programm“ sind
die Wörter hinter seinem Namen.

## Im Debugger

- `F9`: ein Haltepunkt in dieser Zeile; das Programm hält vor ihr an. Ein Klick neben die
  Zeilennummer tut dasselbe
- `F5`: weiter
- `F10`, `F11`, `Shift+F11`: zur nächsten Zeile, in den Aufruf hinein, aus der Prozedur heraus
- `F6`: hält an, wo es gerade ist

Solange das Programm steht, zeigt die Seitenleiste seine Variablen und wer wen aufgerufen hat, und der
Zeiger auf einem Namen zeigt dessen Wert. `F2` oder ein Doppelklick auf eine Variable ändert sie.
„Bedingung …“ im Menü eines Haltepunkts lässt ihn nur manchmal anhalten, etwa bei `n > 100`. Angehalten
wird auch bei einem Fehler, den nichts abfängt, bevor das Programm endet.
[`omg-debug`](../commands/omg-debug.md) tut dasselbe in einem Terminal.

## Mit git

Farben neben dem Text zeigen, welche Zeilen seit dem letzten Commit neu oder geändert sind.
`Ctrl+Shift+G` listet die geänderten Dateien auf; markieren Sie die, die zusammengehören, schreiben Sie,
was Sie gemacht haben, und committen Sie mit `Ctrl+K` und `Ctrl+Enter`. Das Menü „Git“ hat die Branches
und den Verlauf und sendet Commits an andere. Mehr steht beim Befehl [git](../commands/git.md).
