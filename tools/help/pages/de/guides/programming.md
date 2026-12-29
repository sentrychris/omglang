<!-- Translated from English page 7a98ea17. -->

# Programme schreiben

Die Sprache dieses Systems heißt OMG, und alles, was man für sie braucht, ist installiert.

Schreiben Sie dies mit dem [Texteditor](../programs/edit.md) in eine Datei `hello.omg`:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` führt es aus, und das Terminal auch:

    omg hello.omg

`omg --build hello.omg hello` macht daraus ein Programm, das für sich allein läuft.

## Die Sprache in einer Minute

- `alloc x := 1` legt eine Variable an, `x := 2` ändert sie
- `emit x` schreibt eine Zeile
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` ist eine Liste, `{name: "Ada", age: 36}` ein Dict: `d.name`
- `f"{name} is {age}"` setzt Werte in einen Text ein
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` eines von zweien
- `try { } except e { }` und `raise ValueError("no")`
- `# ...` ist für die, die es lesen

Typen kann man dazuschreiben, und sie gelten dann: `proc add(a: Int, b: Int): Int`.

## Module

    import "std/str" as str
    emit str.split("a,b,c", ",")

In `/bin/std` gibt es Module für Texte, Listen, Dateien, Pfade, andere Programme, Zahlen, JSON, TOML, CSV,
reguläre Ausdrücke, Tests und mehr. Jedes sagt an seinem Anfang, was darin ist.

## Fehler finden

- `omg --check hello.omg` sucht danach, ohne das Programm auszuführen, und der Editor tut es bei
  jedem Speichern
- Ein Fehler beim Ausführen nennt die Datei, die Zeile und wer wen aufgerufen hat
- `omg` allein lässt Sie Dinge ausprobieren, Zeile für Zeile
- `omg --profile hello.omg` sagt, wo die Zeit bleibt
- `omg --test tests` führt Tests aus: siehe [omg](../commands/omg.md)

Für Programme aus mehreren Dateien gibt es [OMG Code](../programs/code.md). Es sagt schon beim Schreiben,
was nicht stimmt, und geht ein Programm Zeile für Zeile durch.

## Ein Programm für den Schreibtisch

Der Starter zeigt es, wenn es eine Datei `~/.local/share/applications/hello.desktop` gibt:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

Und eine Seite dieser Hilfe ist eine Textdatei in
`~/.local/share/omg/help/en/programs/hello.md`.
