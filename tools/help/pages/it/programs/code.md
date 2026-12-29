<!-- Translated from English page ab752edb. -->

# OMG Code

Per i programmi in OMG e i progetti di cui fanno parte: dice che cosa non va mentre scrive,
compila ed esegue programmi, e li percorre riga per riga.

«Apri una cartella…» nel menu «File» apre un progetto, «Nuovo progetto…» ne crea uno. I file
sono a sinistra. Come
nell’[editor di testo](edit.md), un testo non salvato è di nuovo lì la volta dopo.

## Mentre scrive

- `Ctrl+Space`: i nomi che potrebbero venire dopo; `Enter` ne sceglie uno, e compaiono anche
  da soli
- `Ctrl+I`: che cos’è il nome su cui si trova il cursore; lasciare il puntatore su un nome fa
  lo stesso
- `F8`, `Shift+F8`: il problema successivo, il precedente; `Alt+Enter` propone come correggerlo
- `Ctrl+Shift+I`: mette in ordine le righe

Una linea rossa sotto una parola è un errore, una gialla qualcosa da guardare.

## Orientarsi

- `F12`: dove è stato creato un nome, anche con `Ctrl` e un clic; `Alt+Left` torna indietro
- `Shift+F12`: tutti i punti in cui viene usato
- `F2`: gli dà un altro nome, in tutti i file insieme
- `Ctrl+P`: un file, da alcune lettere del suo nome
- `Ctrl+Shift+O`, `Ctrl+T`: un nome in questo file, in tutto il progetto
- `Ctrl+Shift+F`, `Ctrl+Shift+H`: cerca un testo in tutti i file, lo sostituisce

## Eseguire

- `F5`: esegue il programma nel debugger; `Ctrl+F5` lo esegue senza
- `F7`: lo compila, come file che funziona da solo
- `Shift+F5`: lo termina
- `Ctrl+Shift+U`, `Ctrl+Shift+M`: ciò che ha scritto, tutti i problemi

«Terminale» nel menu «Visualizza» apre una riga di comando nella cartella del progetto. In
alto si sceglie quale programma eseguire: quello che sta guardando, o sempre lo stesso.
«Argomenti…» nel menu «Programma» sono le parole che seguono il suo nome.

## Nel debugger

- `F9`: un punto di interruzione su questa riga; il programma si ferma prima di eseguirla. Un
  clic accanto al numero della riga fa lo stesso
- `F5`: continua
- `F10`, `F11`, `Shift+F11`: avanza di una riga, entra nella chiamata, esce dalla funzione
- `F6`: lo mette in pausa

Mentre il programma è fermo, il pannello laterale mostra le sue variabili e chi ha chiamato
chi, e il puntatore su un nome ne mostra il valore. `F2` o un doppio clic su una variabile lo
cambia. «Condizione…» nel menu di un punto di interruzione fa sì che si fermi solo a volte,
per esempio con `n > 100`. Si ferma anche a un’eccezione che nessuno gestisce, prima che il
programma termini. [`omg-debug`](../commands/omg-debug.md) fa lo stesso in un terminale.

## Con git

I colori accanto al testo mostrano quali righe sono nuove o modificate dall’ultimo commit.
`Ctrl+Shift+G` elenca i file che sono cambiati; segni quelli che vanno insieme, scriva che
cosa ha fatto, e faccia il commit con `Ctrl+K` e `Ctrl+Enter`. Nel menu «Git» ci sono i branch
e la cronologia, e da lì si inviano i commit ad altri. C’è di più nel comando
[git](../commands/git.md).
