<!-- Translated from English page 98553190. -->

# Das Terminal

Ein Fenster, in dem Sie Befehle tippen, und der Computer antwortet in Buchstaben.

Öffnen Sie „Terminal“ im Starter. Die Zeile, die auf Sie wartet, endet mit `$`. Tippen Sie
das und drücken Sie `Enter`:

    ls

Das sind die Namen Ihrer Dateien. Ein Befehl ist ein Wort, und was dahinter steht, sagt
mehr: `ls -l Pictures` listet den Ordner Pictures mit Größen und Datum auf.

## Die ersten zehn

- [ls](../commands/ls.md): was in einem Ordner ist
- [cd](../commands/sh.md): geht in einen Ordner: `cd Pictures`, `cd ..` wieder heraus, `cd`
  nach Hause
- [pwd](../commands/pwd.md): wo Sie sind
- [cat](../commands/cat.md), [less](../commands/less.md): zeigt einen Text; in less beendet
  `q`
- [cp](../commands/cp.md), [mv](../commands/mv.md), [rm](../commands/rm.md): kopiert,
  verschiebt, löscht; einen Papierkorb gibt es hier nicht
- [mkdir](../commands/mkdir.md): legt einen Ordner an
- [grep](../commands/grep.md): Zeilen, in denen ein Wort steht
- [nano](../commands/nano.md): ändert einen Text, gleich hier; [vi](../commands/vi.md) gibt es auch
- [man](../commands/man.md): die Seite über einen Befehl: `man cp`

## Weniger tippen

- `Tab` ergänzt einen Namen, und zweimal zeigt es, was möglich ist
- `Up` holt den vorigen Befehl zurück, `Ctrl+R` sucht nach einem älteren
- `!!` steht für den letzten Befehl: `admin !!` führt ihn als Verwalter noch einmal aus
- `*` steht für beliebige Buchstaben: `ls *.jpg`
- Dateien lassen sich aus dem Programm Dateien ins Terminal ziehen

Ein Name mit einem Leerzeichen braucht Anführungszeichen: `cat "my letter.txt"`.

## Etwas anhalten

- `Ctrl+C` beendet das Programm, das läuft
- `Ctrl+Z` hält es an; `fg` macht damit weiter, `bg` auch, aber im Hintergrund
- `Ctrl+D` auf einer leeren Zeile geht hinaus

## Befehle zusammensetzen

Was ein Befehl schreibt, kann der nächste lesen, mit `|` dazwischen. Die fünf größten
Dateien eines Ordners:

    du -a Pictures | sort -n -r | head -n 5

Und `>` schreibt es in eine Datei:

    ls -l > list.txt

Was vorher in `list.txt` stand, ist dann weg; `>>` schreibt an ihr Ende.

## Ein eigener Befehl

Schreiben Sie die Zeilen in eine Datei, etwa `hello`:

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

und machen Sie sie zu einem Programm:

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md) hat die ganze Sprache in Kürze.
