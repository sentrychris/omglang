<!-- Translated from English page 72336665. -->

# Scansionare

Scansiona pagine con uno scanner della sua rete o collegato via USB, e le salva come PDF o come
immagini.

1. Metta una pagina sul vetro, o una pila nell’alimentatore
2. Prema «Scansiona», o il tasto `Enter`
3. Lo rifaccia per altre pagine
4. Prema «Salva…», o i tasti `Ctrl+S`

- «Scanner»: uno scanner trovato entra da solo nell’elenco
- «Da»: il vetro o l’alimentatore. Appena c’è carta nell’alimentatore, viene scelto quello, a meno che
  lei non abbia scelto altro
- «Risoluzione»: quanto è fine. 300 dpi vanno bene per le lettere, 600 per le fotografie. Di più rende
  i file molto più grandi
- «Carta»: quanto è grande la pagina. «Tutta» è tutto ciò che lo scanner raggiunge

## Le pagine

I pulsanti sotto una pagina la girano, la spostano in un altro posto fra le altre, o la tolgono.

- `Page Up`, `Page Down`: le pagine, quando la pagina ha la tastiera
- `Ctrl+L`, `Ctrl+R`: gira la pagina a sinistra o a destra
- `Delete`: toglie la pagina

In un PDF tutte le pagine sono in un solo file. Come JPEG o PNG ogni pagina diventa un’immagine, e
quando sono più d’una ricevono dei numeri. Lo sceglie dove scrive il nome.

`Escape` ferma lo scanner. Quando non sta scansionando chiude la finestra, e prima chiede se ci sono
pagine che non ha salvato.

## Le parole

«Le parole si possono cercare» è selezionato. Le parole di ogni pagina vengono lette quando è
stata scansionata, e salvate nel PDF dove nessuno le vede. Così più tardi può trovare la lettera
da ciò che dice, copiarne delle parti e farsela leggere ad alta voce. Una pagina che era alla
rovescia nello scanner viene girata.

Tutto questo avviene sul Suo computer. Niente viene mandato da nessuna parte. La scrittura a
mano non viene letta, e nelle immagini JPEG e PNG non c’è posto per le parole.

## Copie

«Stampa…» o `Ctrl+P` passa le pagine alla finestra che [stampa](print.md). Lì sceglie la stampante e
quante copie fare. Le pagine scansionate su due lati vengono stampate su due lati, se la stampante lo sa
fare. Per questo non serve salvare le pagine.

## Uno scanner che chiede una password

Allora la chiede una finestra di dialogo. Molti scanner vogliono solo una password e nessun nome. La
finestra la dimentica quando la chiude, e non viene scritta da nessuna parte. Se il dialogo dice che altri
potrebbero leggere la password, lo scanner non cifra ciò che gli viene inviato. In quel caso ne usi una
che non apre nient’altro.

Se la finestra chiede se uno scanner è ancora lo stesso, vuol dire che mostra un certificato diverso da
prima. È giusto se è stato configurato di nuovo. Se nessuno l’ha fatto, chieda a chi si occupa della rete.

## Quando non si trova nessuno scanner

Funziona con gli scanner che hanno scritto «AirPrint» o «Mopria» sulla scatola, come molte stampanti
con scanner. Quelli che hanno bisogno di un driver proprio non funzionano.

- È acceso, e sulla stessa rete di questo computer?
- «Aggiungi uno scanner…» prende il suo indirizzo. Lo scanner lo mostra nel suo menu, di solito sotto
  «Rete»
- Con un cavo USB possono volerci alcuni secondi prima che compaia

Nel terminale ci sono i comandi [scan](../commands/scan.md) e
[scanners](../commands/scanners.md). [ocr](../commands/ocr.md) legge immagini che ha già.
