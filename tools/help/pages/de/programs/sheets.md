<!-- Translated from English page b4959e02. -->

# Tabellenkalkulation

Für Tabellen, die rechnen: ein Budget, Noten, Arbeitsstunden, was eine Reise kostet.

Das Programm öffnet und speichert die Dateien von Microsoft Excel seit 2007 (`.xlsx`) und von
LibreOffice (`.ods`) und Tabellen als reinen Text (`.csv`). „Als PDF speichern …“ im Menü „Datei“
macht Seiten, die auf jedem Computer gleich aussehen.

## Formeln

Was mit `=` beginnt, ist eine Formel. Sie zeigt ihr Ergebnis und rechnet es neu aus, wenn sich eine
Zelle ändert, die sie verwendet.

- `=B2*C2`: was in `B2` steht, mal dem, was in `C2` steht
- `=SUM(B2:B9)`: alle Zahlen von `B2` bis `B9` zusammengezählt. `Alt+=` schreibt das für Sie
- `=IF(D2>100, "much", "little")`: eins von beiden
- `=Prices!B2`: eine Zelle des Blatts „Prices“

Sie müssen die Namen der Zellen nicht tippen: Klicken Sie die Zellen an, während Sie die Formel
schreiben, oder ziehen Sie über mehrere. Wenn Sie die ersten Buchstaben einer Funktion tippen, zeigt
eine Liste, welche passen. „Funktion …“ im Menü „Einfügen“ hat sie alle und durchsucht sie danach, was
sie tun. Ihre Namen sind in jeder Sprache die englischen.

Wo man `1,5` für eineinhalb schreibt, wie im Deutschen, steht ein `;` zwischen den Teilen einer
Funktion: `=ROUND(B2; 2)`.

Eine Formel, die an eine andere Stelle kopiert wird, verwendet dort andere Zellen: Eine Zeile weiter
unten nimmt sie die, die eine Zeile weiter unten stehen. Ein `$` verhindert das: `$B$1` ist überall
`B1`. `F4` setzt es ein.

Was in einer Zelle steht, wenn sie nicht berechnet werden kann:

- `#DIV/0!`: etwas wird durch null geteilt
- `#NAME?`: eine Funktion oder einen Namen dieser Art gibt es nicht
- `#REF!`: die Zelle, die gemeint ist, wurde gelöscht
- `#VALUE!`: ein Text steht, wo eine Zahl gebraucht wird
- `#N/A`: was gesucht wird, ist nicht da
- `#SPILL!`: das Ergebnis braucht mehrere Zellen, und eine davon ist nicht leer

## Tasten

- `Enter`, `Tab`: übernimmt die Eingabe und geht nach unten oder zur Seite; mit `Shift` andersherum
- `F2`: ändert, was in der Zelle steht; `Escape` lässt es, wie es war
- `Alt+Enter`: eine neue Zeile in der Zelle
- `Ctrl+Enter`: schreibt dasselbe in alle ausgewählten Zellen
- `Ctrl` mit einer Pfeiltaste: ans Ende der Tabelle; mit `Shift` wird alles bis dorthin ausgewählt
- `Ctrl+Space`, `Shift+Space`: die ganze Spalte, die ganze Zeile; `Ctrl+A` die Tabelle
- `Ctrl+D`, `Ctrl+R`: kopiert die erste Zelle nach unten oder zur Seite
- `Ctrl+Shift+V`: fügt nur die Werte ein
- `Ctrl+Z`, `Ctrl+Y`: nimmt zurück, was Sie zuletzt getan haben, und tut es wieder
- `Ctrl+F`, `F3`: findet, und findet die nächste Stelle; `Ctrl+H` ersetzt
- `Ctrl+G`: geht zu einer Zelle, zum Beispiel `C200`
- `Ctrl+Page Down`, `Ctrl+Page Up`: das nächste Blatt, das vorige
- `Ctrl+1`: alles darüber, wie Zellen aussehen
- `Ctrl+B`, `Ctrl+I`, `Ctrl+U`: fett, kursiv, unterstrichen
- `Ctrl++`, `Ctrl+-`: fügt Zellen ein, löscht Zellen
- `Ctrl+;`: das heutige Datum
- `F6`: von der Tabelle zu den Werkzeugen, zur Formelzeile und zu den Blättern, und zurück

## Mit der Maus

Ziehen Sie über Zellen, um sie auszuwählen. Ihre Summe steht unten im Fenster. Ziehen Sie das kleine
Quadrat an der Ecke der ausgewählten Zellen, um sie fortzusetzen: Aus `1` und `2` wird 3, 4, 5, eine
Formel wird kopiert, ein Datum läuft Tag für Tag weiter. Ziehen Sie am Rand der Auswahl, um sie zu
verschieben.

Ziehen Sie oben die Linie zwischen zwei Buchstaben, um eine Spalte breiter zu machen. Zwei Klicks
darauf machen sie so breit wie nötig.

## Sortieren und Filter

Das Menü „Daten“ sortiert eine Tabelle nach der Spalte, in der Sie sind, oder mit „Sortieren …“ nach
bis zu drei Spalten. „Filter“ setzt einen Knopf auf jede Spalte. Seine Liste sagt, welche Zeilen
gezeigt werden, und die anderen sind nur ausgeblendet: „Alle Zeilen zeigen“ holt sie zurück. In der
ersten Zeile öffnet `Alt+Down` diese Liste. In anderen Zellen bietet es die Texte an, die schon in der
Spalte stehen.

„Zeilen und Spalten fixieren“ im Menü „Ansicht“ hält fest, was über und neben der Zelle steht, in der
Sie sind. So bleiben die Namen der Spalten stehen, wenn Sie nach unten gehen.

## Bedingte Formatierung

Die Farbe einer Zelle kann davon abhängen, was in ihr steht: Rot für alles, was unter null liegt, oder
Grün für die zehn größten Werte. Wählen Sie die Zellen aus, und klicken Sie im Menü „Format“ unter
„Bedingte Formatierung“ auf „Neu …“. Dort sagen Sie, wann sie gilt und wie die Zellen dann aussehen.
Wenn sich ein Wert ändert, ändert sich auch seine Farbe. Im selben Menü gibt es außerdem:

- „Farben vom kleinsten bis zum größten Wert“: kleine Werte bekommen eine Farbe, große eine andere,
  und alle übrigen eine dazwischen
- „Balken je nach Wert“: in jeder Zelle ein Balken, der umso länger ist, je größer der Wert ist
- „Kleine Bilder“: ein Pfeil, eine Ampel oder eine Flagge zeigt, wie groß der Wert ist

Mit einer Formel kann die Farbe von einer anderen Zelle abhängen. Für die Zellen `A2` bis `D9` färbt
`=$C2>100` eine ganze Zeile, wenn der Wert in ihrer Spalte `C` größer als 100 ist. Die Formel ist die
für die erste Zelle, und die anderen verwenden die Zellen neben sich, wie beim Kopieren.

„Alle auf diesem Blatt …“ listet sie auf, damit Sie sie ändern oder entfernen können. Wenn für eine
Zelle zwei gelten, hat die obere Vorrang; „Nach oben verschieben“ und „Nach unten verschieben“
ändern die Reihenfolge.

## Drucken

„Seite …“ im Menü „Datei“ hat das Papier, das, was oben und unten auf jeder Seite steht, und Zeilen,
die auf jeder Seite wiederkommen. „Auf so viele Seiten“ macht dort eine breite Tabelle klein genug für
eine einzige. Ein Blatt lässt sich auch in Teilen [drucken](print.md): Wählen Sie zuerst Zellen aus,
und wählen Sie dann „Nur die ausgewählten Zellen“.

## Dateien anderer Programme

Andere Programme können Dinge, die dieses nicht kann, zum Beispiel Diagramme. Wenn eine Datei etwas
davon hat, nennt es eine Zeile über der Tabelle. Es ist noch in der Datei, bis Sie sie speichern.

Wenn etwas verloren ginge, nennt das Fenster es vor dem Speichern. Speichern Sie dann unter einem
anderen Namen, und die erste Datei bleibt, wie sie ist. Eine `.csv`-Datei behält nur ein Blatt und nur
das, was die Zellen zeigen, keine Formeln und keine Farben.

Wenn eine `.csv`-Datei falsch aussieht, wählen Sie „Aufbau der Datei …“ im Menü „Datei“. Dort sagen
Sie, was zwischen den Spalten steht und welchen Zeichensatz sie verwendet.

## Sicher zu öffnen

Eine Tabelle kann von irgendjemandem kommen. Makros darin werden nie ausgeführt, eine Formel kann
weder Programme starten noch etwas aus dem Internet holen, und eine Formel in einer `.csv`-Datei
bleibt ein Text. Ein Link öffnet sich erst nach einer Frage, die seine Adresse zeigt.

## Nach einem Absturz

Was Sie nicht gespeichert haben, wird alle paar Sekunden festgehalten. Wenn das Programm oder der
Computer anhält, ist die Tabelle wieder da, wenn Sie die Tabellenkalkulation das nächste Mal öffnen.
Speichern Sie sie dann, wenn Sie sie behalten wollen.

## Was es noch nicht kann

Es zeichnet keine Diagramme, zeigt keine Bilder und hat keine Pivot-Tabellen. Regeln dafür, was
eingegeben werden darf, kennt es nicht. Tabellen aus der Zeit vor 2007 (`.xls`) und Tabellen mit einem
Passwort lassen sich nicht öffnen.
