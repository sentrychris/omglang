<!-- Translated from English page db183d46. -->

# Quando qualcosa non va

Che cosa provare, e dove guardare.

## Un programma non risponde

Dopo cinque secondi la sua finestra diventa pallida, e un messaggio chiede se terminarlo. Il suo pulsante nella barra ha «Termina
il programma» nel menu del pulsante destro. Il [monitor di sistema](../programs/monitor.md) può terminare tutto ciò che è suo, e
così [kill](../commands/kill.md) nel terminale. Ciò che non vi era salvato è perso; l’editor di testo conserva comunque il suo
testo.

## La scrivania non risponde

`Ctrl+Alt+Backspace` la termina con tutti i suoi programmi, e porta alla schermata di accesso.

## Il computer non si avvia dopo un aggiornamento

Lo avvii di nuovo: dopo un tentativo non riuscito torna da solo il sistema di prima dell’aggiornamento. Per scegliere a mano,
tenga premuta la barra spaziatrice mentre il computer si avvia. Se non si avvia nessuno dei due, [una chiavetta USB
ripara il disco](install.md).

## Il disco è pieno

Svuoti il cestino, e guardi con [Spazio su disco](../programs/space.md) che cosa è grande. Finché non ci sta più nulla, i programmi
non possono salvare.

## La memoria è piena

I programmi e ciò che hanno aperto occupano memoria. Quando ne resta poca, un messaggio lo dice e nomina
il programma che ne ha di più: lo chiuda, o chiuda qualcosa di ciò che vi è aperto. Quando non ne resta
affatto, il sistema termina il programma che ne ha di più, e un messaggio dice quale era. Il
[monitor di sistema](../programs/monitor.md) mostra quanta ne ha ciascuno.

## Niente rete

La pagina «Rete» delle impostazioni dice ciò che il computer sa. Nel terminale:

    cat /proc/net/status

- `card none`: non c’è una scheda di rete, o è una che OMG OS non conosce.
- `link down`: guardi il cavo.
- Wi-Fi: [omg-wifi](../commands/omg-wifi.md) dice come va e che cosa non ha funzionato l’ultima
  volta.
- `state asking`: il router non ha ancora dato un indirizzo. È acceso?
- `state taken`: un altro computer ha l’indirizzo digitato a mano.
- Una pagina non si apre con il suo nome, ma altre sì: manca il server, non la sua rete.
- Altri non raggiungono un programma di qui: gli serve una regola, veda [La rete](network.md).

## Un dispositivo Bluetooth non si connette

Tenga premuto il suo pulsante Bluetooth, o quello di accensione, finché una luce lampeggia: solo
allora gli altri possono trovarlo. Poi prema «Cerca dispositivi» nella pagina «Bluetooth» delle
impostazioni. La stessa pagina dice se l’adattatore del computer non funziona, e perché. Se nel
frattempo il dispositivo è stato con un altro computer, scelga «Dimentica…» e lo connetta da capo.
La password di un disco cifrato viene chiesta prima che ci sia il Bluetooth: per quella serve la
tastiera del computer, o una con il cavo.
Le cuffie connesse a un telefono spesso non rispondono a nessun altro: prima le disconnetta lì.

## Nessun suono

È silenziato? La barra ha un segno con un altoparlante, e al suo interno un cursore per ogni programma. Se il segno non c’è, non è stata
trovata una scheda audio, o il servizio è terminato: `service log sound` dice perché, e `admin service restart sound` lo riavvia.

## Gli altri non mi sentono

Prema «Prova il microfono» alla pagina «Audio» delle impostazioni e parli: la barra accanto deve muoversi. Se si muove appena,
sposti a destra il cursore qui sopra. Se ci sono più microfoni, scelga quello giusto. Alcune cuffie hanno un interruttore proprio.
Finché un programma è in ascolto, nella barra al bordo dello schermo c’è un microfono rosso, e un clic dice quale è.

## Lettere sbagliate

Scelga la sua tastiera alla pagina «Tastiera» delle impostazioni. Sulle tastiere con due alfabeti il segno nella barra dice quale è
attivo.

## Un comando dice «Permission denied»

Il file è di qualcun altro. `ls -l` dice di chi. Per i file del sistema stesso c’è [admin](../commands/admin.md).

## Qualcuno dovrebbe guardarci

Questo dice di più a chi conosce il sistema:

    uname -a
    dmesg > kernel.txt
    service > services.txt

Si possono inviare come file. Li legga prima: possono contenere i nomi dei suoi file e programmi.
