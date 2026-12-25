<!-- Translated from English page ca6f91c3. -->

# File e cartelle

Ciò che lei fa sta nella sua cartella personale, e il programma File la mostra.

Ognuno ne ha una: `/home/ada` è di Ada, e nessun altro può guardarci dentro. Nel terminale la indica `~`.
Ci sono anche i testi nuovi, le immagini dello schermo e ciò che estrae.

- **Trovare qualcosa**: `Ctrl+F` in [File](../programs/files.md) cerca i nomi nella cartella aperta e in
  tutte quelle che contiene. «Cerca anche dentro i file» nel menu Visualizza cerca i testi secondo ciò che
  contengono.
- **Recuperare qualcosa**: ciò che butta via è nel cestino, a sinistra in File, finché non lo svuota. Lo
  trascini fuori, o scelga «Rimetti dov’era» con il pulsante destro. `Ctrl+Z` annulla l’ultima cosa che ha
  fatto.
- **Scegliere un altro programma** per un tipo di file: pulsante destro, «Apri con», «Un altro programma» e
  «Usalo sempre per questo tipo di file».
- **Estrarre un archivio** (`.zip`, `.tar.gz` e altri): due clic, o «Estrai qui». «Comprimi» ne crea uno.
- **Fare posto**: [Spazio su disco](../programs/space.md) mostra che cosa ne occupa di più. Ciò che è nel
  cestino occupa posto finché il cestino non viene svuotato.

## Chiavette

Una chiavetta USB appare un momento dopo che è stata inserita: File la mostra a sinistra, e i suoi file sono in
`/media`. Prima di toglierla aspetti che tutto sia copiato, e ancora qualche secondo: allora è tutto sulla
chiavetta.

Le chiavette e le schede di memoria fino a 32 GB hanno per lo più FAT32, che viene letto e scritto.

## File nascosti

I nomi che cominciano con un punto non sono mostrati. I programmi vi tengono le loro impostazioni, per lo più in
`~/.config`. `Ctrl+H` li mostra.

## Nel terminale

[ls](../commands/ls.md) mostra che cosa c’è in una cartella, [cp](../commands/cp.md) copia,
[mv](../commands/mv.md) sposta e rinomina, [find](../commands/find.md) cerca file e
[grep](../commands/grep.md) parole al loro interno. [rm](../commands/rm.md) elimina subito: non conosce il
cestino.
