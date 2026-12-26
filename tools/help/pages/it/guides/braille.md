<!-- Translated from English page a5223132. -->

# Braille

Un display Braille mostra con punti in rilievo dov’è la tastiera, e i suoi tasti fanno tutto quello
che fa una tastiera.

Lo colleghi alla porta USB. Dopo qualche secondo mostra qualcosa, anche all’accesso; la voce del
[lettore dello schermo](access.md) può essere accesa o spenta. OMG OS conosce i display che seguono
lo standard USB per il Braille del 2018, e quelli che parlano come quelli di Baum. Non ne conosce
altri, e nessuno con Bluetooth.

## Che cosa mostra

- Dove è arrivato: il nome, che cos’è e come è impostato. `⣏⣿⣹` è spuntato, `⣏⣀⣹` no.
- In un testo la riga in cui si trova, con i punti 7 e 8 sotto il cursore.
- I messaggi, per qualche secondo o finché non preme un tasto.

Scrive nella lingua della finestra, nelle 19 lingue del desktop. L’inglese e il tedesco possono
avere le contrazioni.

## I suoi tasti

- Accanto alle celle, avanti e indietro: il resto della riga, poi la cosa seguente nella finestra, o
  quella prima. La tastiera resta dov’è.
- Sopra una cella: ci mette il cursore, o preme il pulsante.
- I punti da 1 a 6 scrivono una lettera, e con il punto 7 una maiuscola.
- Il punto 7 da solo è `Backspace`, il punto 8 è `Enter`.

Questi si premono insieme alla barra spaziatrice:

| Punti | |
| --- | --- |
| 1, 4, 3, 6 | `Up`, `Down`, `Left`, `Right` |
| 4-5, 1-2 | `Tab`, `Shift+Tab` |
| 1-5 | `Escape` |
| 1-4-5 | `Delete` |
| 2, 5 | una parola indietro, una parola avanti |
| 1-3, 4-6 | `Home`, `End` |
| 2-3, 5-6 | `Page Up`, `Page Down` |
| 1-4, 1-3-4, 2-3-4, 2-4-5-6 | `Ctrl`, `Alt`, `Shift` o `Logo` per il tasto seguente; premuto due volte, finché non lo preme di nuovo |
| 1-2-4 | la lettera seguente è un tasto da `F1` (a) a `F12` (l) |
| 1-2-3-4-5-6 | i programmi |
| 1-2-5 | dove sono? |
| 2-3-4-5, 1-3-4-5 | il nome della finestra; i messaggi che contiene |
| 1-2-3-6 | la voce accesa o spenta |
| 1-2-4-5 | contrazioni sì o no |

## Scrivere

Con le contrazioni una parola compare quando dopo di essa preme la barra spaziatrice. In un
terminale e nelle password ogni lettera conta subito, e niente è abbreviato. In giapponese e cinese
si scrivono i suoni, e i segni si scelgono [come con una tastiera](typing.md).

## Per chi vede

«Mostralo sullo schermo», nella pagina «Accessibilità» delle
[impostazioni](../programs/settings.md), mette un’immagine del display lungo il bordo superiore
dello schermo, con quello che dicono i punti. Un clic su una cella è il tasto che sta sopra.
Funziona anche senza un display.

Nessuno ha ancora usato OMG OS con un vero display Braille, e nessuno che legga il Braille l’ha
controllato. Se qualcosa è sbagliato, è un errore del sistema e non suo.
