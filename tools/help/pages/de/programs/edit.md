<!-- Translated from English page fcaf536f. -->

# Texteditor

Für Briefe und Notizen, und für Programme.

Er fragt nie, ob gespeichert werden soll, wenn Sie das Fenster schließen: Ein Text, der
nicht gespeichert ist, ist beim nächsten Mal wieder da, mit einem Punkt vor seinem Namen,
auch nach einem Absturz. Die Datei selbst ändert sich erst, wenn Sie mit `Ctrl+S` speichern.

## Tasten

- `Ctrl+N`, `Ctrl+O`, `Ctrl+S`: ein neuer Text, öffnet einen, speichert ihn
- `Ctrl+Shift+S`: speichert ihn unter einem anderen Namen
- `Ctrl+P`: [druckt](print.md) ihn, gespeichert oder nicht
- `Ctrl+W`: schließt diesen Text; `Ctrl+Page Up`, `Ctrl+Page Down` gehen zu den anderen
- `Ctrl+F`, `F3`: sucht, und sucht das Nächste; `Ctrl+H` ersetzt
- `Ctrl+G`: geht zu einer Zeile
- `Tab`, `Shift+Tab`: rückt die markierten Zeilen nach rechts, nach links
- `Ctrl+D`: die Zeile noch einmal; `Ctrl+Shift+K` löscht sie
- `Alt+Up`, `Alt+Down`: verschiebt die Zeile
- `Ctrl++`, `Ctrl+-`: größer, kleiner

## Für Programme

- `F5`: startet es; `Ctrl+F5` mit Wörtern hinter seinem Namen; `Shift+F5` hält es an
- `F6`: baut es
- `F7`: prüft es, und `F8` geht zum nächsten Fehler; auch das Speichern prüft es
- `Ctrl+Shift+I`: bringt es in Form
- `Ctrl+/`: macht die Zeilen zu Kommentaren, oder wieder nicht
- `Ctrl+B`: zur anderen Klammer

Wonach Sie suchen, ist ein Muster: `.` ist ein beliebiger Buchstabe, `[0-9]+` eine Zahl und
`\.` ein Punkt.

## Dateien von älteren Computern

Ein älteres Programm schreibt vielleicht einen anderen Zeichensatz als UTF-8, etwa
Windows-1251. Der Editor findet heraus, welchen, zeigt ihn unten an und speichert die Datei
wieder so. Sind die Buchstaben falsch, wählen Sie „Zeichensatz“ im Menü „Datei“, und dort
den, mit dem sie stimmen.
