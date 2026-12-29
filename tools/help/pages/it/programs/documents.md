<!-- Translated from English page 04d210e5. -->

# Documenti

Mostra file PDF: libri, moduli, diapositive, tutto ciò che è fatto per avere ovunque lo stesso aspetto.

- `Page Down`, `Page Up` o la rotella: avanti, indietro; `Ctrl+Page Down` una pagina intera
- `Ctrl+Home`, `Ctrl+End`: la prima pagina, l’ultima
- `Ctrl+G`: a una pagina, con il suo numero
- `Ctrl++`, `Ctrl+-` o la rotella con `Ctrl`: più grande, più piccolo
- `Ctrl+1`: la pagina intera; `Ctrl+2`: larga come la finestra; `Ctrl+0`: come sulla carta
- `Ctrl+R`: gira le pagine. Il file resta com’è
- `F9`: l’indice e piccole immagini di tutte le pagine, di lato
- `Ctrl+F`: trova parole; `F3` il punto seguente, `Shift+F3` quello prima
- `Ctrl+C`: copia le parole che ha segnato con il mouse
- `Alt+Left`: torna dov’era prima di seguire un collegamento
- `F5`: una presentazione, una pagina dopo l’altra su tutto lo schermo; `Escape` la termina
- `Ctrl+P`: lo stampa, vedi [Stampare](print.md)
- `Ctrl+H`, `Ctrl+U`, `Ctrl+K`: evidenzia le parole che ha segnato, le sottolinea, le barra
- `Ctrl+S`: salva ciò che ha compilato o scritto; `Ctrl+Shift+S` salva una copia

Ogni documento si apre alla pagina dove l’ha lasciato. Quando il suo file cambia, la finestra mostra
quello nuovo.

Un documento bloccato chiede la sua password. La finestra non la conserva.

## Moduli

Dove può scrivere qualcosa, la pagina è azzurra. Faccia clic lì, o vada da un campo all’altro con
`Tab`. `Space` spunta una casella, `Enter` termina una riga. `Ctrl+Z` annulla l’ultima cosa che ha
fatto.

Niente è nel file finché non lo salva. La finestra chiede prima di chiudersi con qualcosa che non è
salvato. Può anche stampare un modulo senza salvarlo.

I numeri e le date hanno l’aspetto voluto dall’autore. Li scriva come preferisce: la finestra dice che
cosa non va quando non riesce a leggerne uno. Le somme consuete vengono calcolate mentre scrive. Quando
un modulo ne ha altre, la finestra dice che deve compilarle lei.

Un pulsante che invia un modulo via internet qui non fa niente. Salvi il modulo e invii il file.

Se qualcuno ha firmato il documento, la finestra chiede prima della prima modifica, perché dopo la firma
potrebbe non valere più. Alcuni autori non permettono che i loro moduli vengano compilati; la finestra
lo dice.

## Note

Segni delle parole con il mouse e prema `Ctrl+H`. Il pulsante con la penna offre altro: un foglietto con
una nota, parole che scrive sulla pagina, e il disegno. Cambia anche i colori. Faccia clic su una nota
per sceglierla, e prema `Enter` per leggerla o `Delete` per rimuoverla.

Di lato c’è un elenco di tutte le note. Restano nel documento quando lo salva, così le vedono anche gli
altri.

## Pagine scansionate

Una pagina scansionata è un’immagine. La finestra legge le parole che contiene un attimo dopo
che Lei è arrivato alla pagina. Allora può selezionarle e copiarle, e il lettore dello schermo
le dice. Quando cerca qualcosa vengono lette tutte le pagine, e ci vogliono uno o due secondi
per ciascuna.

«Rendi ricercabili le pagine scansionate» nel menu «Pagine» scrive queste parole nel documento,
dove nessuno le vede, perché anche altri programmi le trovino. Lo salvi per conservarle.

Si legge ciò che è stampato, non ciò che è scritto a mano. Nelle copie cattive ci sono errori:
confronti nomi e numeri con l’immagine.

## Pagine

`F9` mostra piccole immagini di tutte le pagine, e il menu «Pagine» ha ciò che si può fare con esse. Ne
scelga una con un clic, più d’una con `Ctrl` o `Shift`, e le ruoti, le sposti o le rimuova. Può anche
trascinarle in un altro posto con il mouse, o premere `Alt+Up`, `Alt+Down` e `Delete`. `Ctrl+Z` annulla.

«Inserisci un altro documento…» mette tutte le pagine di un altro file PDF dietro quelle che ha scelto.
«Salva queste pagine con nome…» ne fa un documento a sé.

Quando salva, le pagine che ha rimosso spariscono dal file, con tutto ciò che c’era sopra.

Le pagine di un documento che qualcuno ha firmato devono restare come sono. Può comunque salvarne alcune
come documento a sé, senza la firma.

## Firmare

«Firma…» nel menu «File» mette la sua firma nel documento. Faccia clic dove deve stare, o prema `Enter`.
La prima volta crea la sua firma: un nome e una password. Se un’autorità gliene ha data una come file
(`.p12` o `.pfx`), usi quella. Ne conservi una copia, e la password: nessuno può ridargliele.

Quando qualcuno ha firmato un documento, una riga sopra la pagina dice chi, e se la firma è corretta.
Dietro «Firme…» vede quando è stato firmato, che cosa è stato modificato dopo, e il documento com’era
allora.

Chiunque può scrivere qualsiasi nome in una firma. Ogni firma ha un numero: lo chieda alla persona, per
esempio al telefono, e confronti i due. Poi dica che conosce questa firma. Non viene controllato se
qualcuno ha ritirato la propria.

Un servizio su internet può confermare quando ha firmato, così gli altri non devono credere al suo
orologio. Spunti «Fai confermare l’ora da un servizio» e scriva sotto il suo indirizzo, come lo indica
l’autorità. Il servizio riceve un numero e non viene a sapere nulla del documento.

Alcuni documenti stabiliscono quali campi devono restare come sono dopo una firma. La finestra lo dice
prima che firmi, e dopo nessuno può più modificare qui quei campi.

## Sicuro da aprire

Un documento può venire da chiunque. Niente di ciò che contiene viene mai eseguito, e uno che è
danneggiato o fatto per nuocere non può trascinare con sé la finestra. Un collegamento al web si apre
solo dopo una domanda che ne mostra l’indirizzo.

## Che cosa non sa ancora fare

Non cambia ciò che c’è sulle pagine. Le chiavi su carte non possono essere usate per firmare.

In un terminale [pdftotext](../commands/pdftotext.md) scrive il testo di un documento,
[pdfinfo](../commands/pdfinfo.md) dice che cosa se ne sa, e [pdftoppm](../commands/pdftoppm.md)
fa immagini delle sue pagine. [pdfunite](../commands/pdfunite.md) unisce documenti, e
[pdfseparate](../commands/pdfseparate.md) ne divide uno. [ocr](../commands/ocr.md) legge pagine
scansionate.
