<!-- Translated from English page fcaf536f. -->

# Editor di testo

Per lettere e appunti, e per programmi.

Non chiede mai se salvare quando chiude la finestra: un testo non salvato è di nuovo lì la
volta dopo, con un punto davanti al nome, anche dopo un arresto improvviso. Il file stesso
cambia solo quando lo salva con `Ctrl+S`.

## Tasti

- `Ctrl+N`, `Ctrl+O`, `Ctrl+S`: un testo nuovo, ne apre uno, lo salva
- `Ctrl+Shift+S`: lo salva con un altro nome
- `Ctrl+P`: lo [stampa](print.md), salvato o no
- `Ctrl+W`: chiude questo testo; `Ctrl+Page Up`, `Ctrl+Page Down` vanno agli altri
- `Ctrl+F`, `F3`: trova, e trova il successivo; `Ctrl+H` sostituisce
- `Ctrl+G`: va a una riga
- `Tab`, `Shift+Tab`: sposta le righe selezionate a destra, a sinistra
- `Ctrl+D`: la riga ancora una volta; `Ctrl+Shift+K` la elimina
- `Alt+Up`, `Alt+Down`: sposta la riga
- `Ctrl++`, `Ctrl+-`: più grande, più piccolo

## Per i programmi

- `F5`: lo esegue; `Ctrl+F5` con parole dietro il suo nome; `Shift+F5` lo ferma
- `F6`: lo costruisce
- `F7`: lo controlla, e `F8` va all’errore successivo; anche salvando viene controllato
- `Ctrl+Shift+I`: lo mette in ordine
- `Ctrl+/`: rende le righe commenti, o il contrario
- `Ctrl+B`: all’altra parentesi

Ciò che si cerca è un modello: `.` è una lettera qualsiasi, `[0-9]+` un numero e `\.` un
punto.

## File di computer più vecchi

Un programma vecchio può scrivere con un insieme di caratteri diverso da UTF-8, per esempio
Windows-1251. L’editor scopre quale, lo mostra in basso e salva il file con lo stesso. Se le
lettere sono sbagliate, scegliere «Caratteri» nel menu «File», e lì l’insieme con cui sono
giuste.
