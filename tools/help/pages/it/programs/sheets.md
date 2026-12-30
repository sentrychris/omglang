<!-- Translated from English page b4959e02. -->

# Foglio di calcolo

Per tabelle che fanno i conti: un bilancio, voti, ore, quanto costa un viaggio.

Apre e salva i file di Microsoft Excel dal 2007 (`.xlsx`) e di LibreOffice (`.ods`), e tabelle come
testo semplice (`.csv`). «Salva come PDF…», nel menu «File», crea pagine che hanno lo stesso aspetto su
ogni computer.

## Formule

Ciò che comincia con `=` è una formula. Mostra il suo risultato, e lo ricalcola quando cambia una cella
che usa.

- `=B2*C2`: ciò che c’è in `B2` per ciò che c’è in `C2`
- `=SUM(B2:B9)`: la somma di tutti i numeri da `B2` a `B9`. `Alt+=` la scrive al suo posto
- `=IF(D2>100, "much", "little")`: una di due cose
- `=Prices!B2`: una cella del foglio «Prices»

Non serve scrivere i nomi delle celle: faccia clic sulle celle mentre scrive la formula, o trascini su
più di una. Quando scrive le prime lettere di una funzione, un elenco mostra quelle che corrispondono.
«Funzione…», nel menu «Inserisci», le ha tutte e le cerca per quello che fanno. I loro nomi sono quelli
inglesi in ogni lingua.

Dove si scrive `1,5` per uno e mezzo, come in italiano, tra le parti di una funzione sta un `;`:
`=ROUND(B2; 2)`.

Una formula copiata in un altro posto usa lì altre celle: una riga più in basso prende quelle una riga
più in basso. Un `$` lo impedisce: `$B$1` è `B1` dappertutto. `F4` lo mette.

Che cosa dice una cella quando non si può calcolare:

- `#DIV/0!`: qualcosa viene diviso per zero
- `#NAME?`: non c’è una funzione o un nome così
- `#REF!`: la cella a cui si riferisce è stata eliminata
- `#VALUE!`: c’è un testo dove serve un numero
- `#N/A`: ciò che si cerca non c’è
- `#SPILL!`: il risultato ha bisogno di più celle, e una di esse non è vuota

## Tasti

- `Enter`, `Tab`: conferma ciò che ha scritto e va avanti, in basso o di lato; con `Shift` al contrario
- `F2`: modifica ciò che c’è nella cella; `Escape` lo lascia com’era
- `Alt+Enter`: una nuova riga nella cella
- `Ctrl+Enter`: scrive la stessa cosa in tutte le celle selezionate
- `Ctrl` con una freccia: alla fine della tabella; con `Shift` si seleziona tutto fino a lì
- `Ctrl+Space`, `Shift+Space`: tutta la colonna, tutta la riga; `Ctrl+A` la tabella
- `Ctrl+D`, `Ctrl+R`: copia la prima cella in basso, o di lato
- `Ctrl+Shift+V`: incolla solo i valori
- `Ctrl+Z`, `Ctrl+Y`: annulla l’ultima cosa che ha fatto, e la rifà
- `Ctrl+F`, `F3`: cerca, e cerca il prossimo; `Ctrl+H` sostituisce
- `Ctrl+G`: va a una cella, per esempio `C200`
- `Ctrl+Page Down`, `Ctrl+Page Up`: il foglio successivo, il precedente
- `Ctrl+1`: tutto sull’aspetto delle celle
- `Ctrl+B`, `Ctrl+I`, `Ctrl+U`: grassetto, corsivo, sottolineato
- `Ctrl++`, `Ctrl+-`: aggiunge celle, toglie celle
- `Ctrl+;`: la data di oggi
- `F6`: dalla tabella agli strumenti, alla barra della formula e ai fogli, e ritorno

## Con il mouse

Trascini sulle celle per selezionarle. La loro somma è in basso nella finestra. Trascini il quadratino
all’angolo delle celle selezionate per continuarle: `1` e `2` proseguono con 3, 4, 5, una formula viene
copiata, una data va avanti giorno per giorno. Trascini il bordo di ciò che è selezionato per spostarlo.

Trascini la linea fra due lettere in alto per allargare una colonna. Due clic lì la fanno larga quanto
serve.

## Ordinare e filtrare

Il menu «Dati» ordina una tabella secondo la colonna in cui si trova, o con «Ordina…» secondo fino a tre
colonne. «Filtro» mette un pulsante su ogni colonna. Il suo elenco dice quali righe si vedono; le altre
sono soltanto nascoste, e «Mostra tutte le righe» le riporta. Nella prima riga `Alt+Down` apre
quell’elenco. Nelle altre celle propone i testi che sono già nella colonna.

«Tieni in vista righe e colonne», nel menu «Visualizza», tiene fermo ciò che sta sopra e accanto alla cella
in cui si trova, così i nomi delle colonne restano lì quando scende.

## Formattazione condizionale

Le celle possono prendere un colore in base a ciò che contengono: rosso per tutto ciò che è sotto lo
zero, o verde per i dieci valori più grandi. Selezioni le celle e scelga «Nuovo…» in «Formattazione
condizionale», nel menu «Formato». Lì si dice quando si applica e che aspetto hanno allora le celle.
Quando cambia un valore, cambia anche il suo colore. Nello stesso menu ci sono anche:

- «Colori dal più piccolo al più grande»: i valori piccoli hanno un colore, quelli grandi un altro,
  e gli altri uno intermedio
- «Barre in base al valore»: una barra in ogni cella
- «Immagini piccole»: una freccia, un semaforo o una bandiera che dice quanto è grande il valore

Con una formula il colore può dipendere da un’altra cella. Per le celle da `A2` a `D9`, `=$C2>100`
colora un’intera riga quando la sua cella nella colonna `C` è maggiore di 100. La formula è quella
della prima cella, e le altre usano le celle corrispondenti, come quando la si copia.

«Tutte quelle di questo foglio…» le mostra in un elenco, per modificarle o rimuoverle. Quando due di
esse valgono per la stessa cella, conta per prima quella più in alto; «Sposta in alto» e «Sposta in
basso» ne cambiano l’ordine.

## Stampare

«Pagina…», nel menu «File», ha la carta, ciò che sta in alto e in basso su ogni pagina, e le righe che si
ripetono su tutte le pagine. Lì «In un numero fisso di pagine» rimpicciolisce una tabella larga finché ne
basta una. Si può anche [stampare](print.md) solo una parte di un foglio: selezioni prima le celle, e scelga
«Solo le celle selezionate».

## File di altri programmi

Altri programmi sanno fare cose che questo non sa fare, come i grafici. Quando un file ne contiene, una
riga sopra la tabella le nomina. Sono ancora nel file finché non lo salva.

Quando qualcosa andrebbe perso, la finestra lo dice prima di salvare. Salvi allora con un altro nome, e il
primo file resta com’è. Un file `.csv` conserva un solo foglio e solo ciò che le celle mostrano, senza
formule e senza colori.

Quando un file `.csv` non si vede bene, scelga «Com’è scritto il file…» nel menu «File». Lì si dice che cosa
sta tra le colonne, e quali lettere usa.

## Sicuro da aprire

Una tabella può venire da chiunque. Le sue macro non vengono mai eseguite, una formula non può avviare
programmi né prendere qualcosa da Internet, e una formula in un file `.csv` resta un testo. Un collegamento
si apre solo dopo una domanda che ne mostra l’indirizzo.

## Dopo un arresto improvviso

Ciò che non ha salvato viene conservato ogni pochi secondi. Se il programma o il computer si ferma, la
tabella è di nuovo lì la prossima volta che apre il foglio di calcolo. La salvi allora, se vuole tenerla.

## Che cosa non sa ancora fare

Non disegna grafici, non mostra immagini e non ha tabelle pivot. Non conosce le regole per ciò che si
può scrivere in una cella. Le tabelle di prima del 2007 (`.xls`) e quelle con una password non si
possono aprire.
