<!-- Translated from English page 98553190. -->

# Il terminale

Una finestra in cui si scrivono comandi, e il computer risponde con lettere.

Apra «Terminale» nel menu dei programmi. La riga che La aspetta finisce con `$`. Scriva
questo e prema `Enter`:

    ls

Questi sono i nomi dei Suoi file. Un comando è una parola, e ciò che segue dice di più:
`ls -l Pictures` elenca la cartella Pictures con dimensioni e date.

## I primi dieci

- [ls](../commands/ls.md): che cosa c’è in una cartella
- [cd](../commands/sh.md): entra in una cartella: `cd Pictures`, `cd ..` ne esce, `cd` torna
  a casa
- [pwd](../commands/pwd.md): dove si trova
- [cat](../commands/cat.md), [less](../commands/less.md): mostra un testo; in less `q`
  termina
- [cp](../commands/cp.md), [mv](../commands/mv.md), [rm](../commands/rm.md): copia, sposta,
  elimina; qui non c’è un cestino
- [mkdir](../commands/mkdir.md): crea una cartella
- [grep](../commands/grep.md): le righe che contengono una parola
- [nano](../commands/nano.md): modifica un testo, proprio qui; c’è anche [vi](../commands/vi.md)
- [man](../commands/man.md): la pagina su un comando: `man cp`

## Scrivere meno

- `Tab` completa un nome, e due volte mostra che cosa è possibile
- `Up` riporta il comando precedente, `Ctrl+R` ne cerca uno più vecchio
- `!!` sta per l’ultimo comando: `admin !!` lo esegue di nuovo come amministratore
- `*` sta per lettere qualsiasi: `ls *.jpg`
- I file si possono trascinare dal programma File nel terminale

Un nome che contiene uno spazio vuole le virgolette: `cat "my letter.txt"`.

## Fermare qualcosa

- `Ctrl+C` termina il programma in esecuzione
- `Ctrl+Z` lo sospende; `fg` lo riprende, `bg` anche, ma dietro le quinte
- `Ctrl+D` su una riga vuota esce

## Mettere insieme i comandi

Ciò che scrive un comando può leggerlo il successivo, con `|` in mezzo. I cinque file più
grandi di una cartella:

    du -a Pictures | sort -n -r | head -n 5

E `>` lo scrive in un file:

    ls -l > list.txt

Ciò che c’era in `list.txt` allora è perso; `>>` scrive alla fine.

## Un comando proprio

Scriva le righe in un file, per esempio `hello`:

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

e ne faccia un programma:

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md) ha tutto il linguaggio in breve.
