<!-- Translated from English page 7a98ea17. -->

# Programma’s schrijven

De taal van dit systeem heet OMG, en alles om ermee te werken is geïnstalleerd.

Schrijf dit met de [teksteditor](../programs/edit.md) in een bestand `hello.omg`:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` voert het uit, en de terminal ook:

    omg hello.omg

`omg --build hello.omg hello` maakt er een programma van dat op zichzelf draait.

## De taal in een minuut

- `alloc x := 1` maakt een variabele, `x := 2` verandert die
- `emit x` schrijft een regel
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` is een lijst, `{name: "Ada", age: 36}` een woordenboek: `d.name`
- `f"{name} is {age}"` zet waarden in een tekst
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` een van de twee
- `try { } except e { }`, en `raise ValueError("no")`
- `# ...` is voor wie het leest

Typen kunnen erbij worden geschreven, en dan gelden ze: `proc add(a: Int, b: Int): Int`.

## Modules

    import "std/str" as str
    emit str.split("a,b,c", ",")

In `/bin/std` staan modules voor teksten, lijsten, bestanden, paden, andere programma’s, getallen, JSON, TOML, CSV,
reguliere expressies, tests en meer. Elke module zegt aan het begin wat erin zit.

## Fouten vinden

- `omg --check hello.omg` zoekt ernaar zonder het programma uit te voeren, en de editor doet dat telkens als u
  bewaart
- Een fout tijdens het uitvoeren noemt het bestand, de regel, en wie wie heeft aangeroepen
- `omg` alleen laat u dingen uitproberen, regel voor regel
- `omg --profile hello.omg` zegt waar de tijd blijft
- `omg --test tests` voert tests uit: zie [omg](../commands/omg.md)

Voor programma’s van meerdere bestanden is er [OMG Code](../programs/code.md). Het zegt al tijdens het
schrijven wat er niet klopt, en loopt een programma regel voor regel door.

## Een programma voor het bureaublad

De starter toont het als er een bestand `~/.local/share/applications/hello.desktop` is:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

En een pagina van deze hulp is een tekstbestand in
`~/.local/share/omg/help/en/programs/hello.md`.
