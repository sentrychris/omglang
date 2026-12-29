<!-- Translated from English page 7a98ea17. -->

# Scrivere programmi

Il linguaggio di questo sistema si chiama OMG, e tutto ciò che serve per usarlo è installato.

Scriva questo con l’[editor di testo](../programs/edit.md) in un file `hello.omg`:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` lo esegue, e così fa il terminale:

    omg hello.omg

`omg --build hello.omg hello` ne fa un programma che funziona da solo.

## Il linguaggio in un minuto

- `alloc x := 1` crea una variabile, `x := 2` la cambia
- `emit x` scrive una riga
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` è una lista, `{name: "Ada", age: 36}` un dizionario: `d.name`
- `f"{name} is {age}"` mette valori in un testo
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` uno dei due
- `try { } except e { }`, e `raise ValueError("no")`
- `# ...` è per chi lo legge

I tipi si possono scrivere, e allora valgono: `proc add(a: Int, b: Int): Int`.

## Moduli

    import "std/str" as str
    emit str.split("a,b,c", ",")

In `/bin/std` ci sono moduli per testi, liste, file, percorsi, altri programmi, numeri, JSON, TOML, CSV,
espressioni regolari, test e altro. Ognuno dice all’inizio che cosa contiene.

## Trovare gli errori

- `omg --check hello.omg` li cerca senza eseguirlo, e l’editor lo fa ogni volta che Lei
  salva
- Un errore durante l’esecuzione dice il file, la riga, e chi ha chiamato chi
- `omg` da solo permette di provare le cose, una riga alla volta
- `omg --profile hello.omg` dice dove va il tempo
- `omg --test tests` esegue dei test: veda [omg](../commands/omg.md)

Per i programmi di più file c’è [OMG Code](../programs/code.md). Dice che cosa non va mentre
scrive, e percorre un programma riga per riga.

## Un programma per il desktop

L’elenco dei programmi lo mostra quando c’è un file `~/.local/share/applications/hello.desktop`:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

E una pagina di questo aiuto è un file di testo in
`~/.local/share/omg/help/en/programs/hello.md`.
