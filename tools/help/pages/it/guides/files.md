<!-- Translated from English page 037999ab. -->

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

## Chiavette USB

Una chiavetta USB appare un momento dopo che è stata inserita: File la mostra a sinistra, e i
suoi file sono in `/media`. Prima di toglierla, faccia clic lì sul suo nome con il pulsante
destro e scelga «Espelli»: un messaggio dice quando tutto è scritto.

Le chiavette e le schede di memoria hanno FAT32 o exFAT, che vengono letti e scritti. I file di
Windows (NTFS) e Linux (ext4, btrfs, XFS) si possono solo leggere. Quelli di Windows si possono
modificare dopo aver scelto «Consenti modifiche...» nello stesso menu di «Espelli». Se una chiavetta
è cifrata, il desktop chiede la sua password.

[Chiavette USB](../programs/sticks.md) cancella una chiavetta e la cifra.

## Fotocamere e telefoni

Colleghi l’apparecchio con un cavo USB e scelga "Mostra i suoi file" nel messaggio che compare, o
il suo nome a sinistra in File. Un telefono deve essere sbloccato, e chiede a che cosa serve il
cavo: scelga il trasferimento di file, comunque lo chiami il Suo telefono. Copi da lì le Sue
immagini nella Sua cartella, come qualsiasi altro file.

Le immagini della maggior parte delle fotocamere e dei telefoni sono nella cartella `DCIM`. I
telefoni accettano anche file, la maggior parte delle fotocamere no. Se ha copiato qualcosa su un
telefono, scelga "Espelli" nel menu del suo nome prima di scollegarlo.

Su questi apparecchi non c’è un cestino: il programma chiede prima di eliminare qualcosa per
sempre.

## Backup

Un disco si può rompere e un computer può essere rubato. [Backup](../programs/backup.md)
conserva versioni precedenti dei Suoi file su una chiavetta, anche da solo ogni volta che viene
inserita, e recupera singoli file.

## File nascosti

I nomi che cominciano con un punto non sono mostrati. I programmi vi tengono le loro impostazioni, per lo più in
`~/.config`. `Ctrl+H` li mostra.

## Nel terminale

[ls](../commands/ls.md) mostra che cosa c’è in una cartella, [cp](../commands/cp.md) copia,
[mv](../commands/mv.md) sposta e rinomina, [find](../commands/find.md) cerca file e
[grep](../commands/grep.md) parole al loro interno. [rm](../commands/rm.md) elimina subito: non conosce il
cestino.
