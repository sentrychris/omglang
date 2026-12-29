<!-- Translated from English page a955b7d9. -->

# Installazione

Come OMG OS passa da una chiavetta o da un’immagine a un disco del computer.

OMG OS può prendere un disco intero, e allora **tutto ciò che contiene va perso**. Oppure usa
lo spazio libero di un disco con Windows o Linux e lascia il resto com’è. Entrambe le cose sono
state provate solo in macchine virtuali e mai su un computer vero: ne usi uno il cui disco può
andare perso, o [faccia prima una copia](files.md) di tutti i file.

1. Avvii il computer dalla chiavetta o dall’immagine.
2. Apra «Installa OMG OS» nel menu dei programmi, o scriva `admin omg-install` nel terminale.
3. Scelga il disco. Quelli che non si possono usare dicono perché. Se ha abbastanza spazio
   libero, scelga se tenere tutto ciò che contiene.
4. Dia un nome al computer, e dica dove si trova.
5. Dica se i Suoi file vanno cifrati. Allora chi porta via il disco non può leggerli, e il
   computer chiede una password a ogni avvio. **Se la dimentica, i file sono persi.** Questo
   non si può cambiare in seguito.
6. L’ultima domanda mostra ancora una volta quale disco è, che cosa va perso e che cosa resta,
   e dice quali parole deve scrivere. Prima di allora non viene scritto nulla.

Poi scrive, rilegge tutto e confronta. Tolga la chiavetta e riavvii. Il nuovo sistema chiede
chi lo usa.

Il disco deve avere due volte lo spazio per il sistema, perché un
[aggiornamento](../commands/omg-update.md) si mette accanto a quello in funzione, e circa 150
MB in più. Possono avviarlo i computer con BIOS e con UEFI, ma non finché Secure Boot è attivo:
si disattiva nella configurazione del computer.

## Accanto a Windows o Linux

Il computer deve avviarsi con UEFI, e sul disco deve esserci 1 GB o più che non appartiene a
nessuna partizione. Prima di tutto:

- **Copi i Suoi file** altrove. Un errore nella tabella di un disco lo rende tutto illeggibile
- **Faccia spazio**: in Windows il programma per gestire i dischi può ridurre una partizione.
  Lasci com’è ciò che si libera
- **Tenga pronta la chiave di ripristino** se Windows cifra il suo disco (BitLocker). Potrebbe
  chiederla in seguito
- **Spenga Windows del tutto**: tenga premuto Maiusc mentre fa clic sul pulsante. Altrimenti
  dorme soltanto, e i suoi file sono ancora aperti

Quando il computer si avvia, OMG OS mostra per cinque secondi gli altri sistemi, e un numero ne
avvia uno. Anche il desktop può riavviare con loro, là dove lo si spegne.
[omg-start](../commands/omg-start.md) cambia l’ordine.

## Un sistema installato non parte più

Avvii dalla chiavetta, apra «Installa OMG OS», scelga il disco e «Ripara il sistema che c’è
sopra». Questo mette il sistema della chiavetta accanto a quello sul disco. Tutto ciò che è in
`/home` e `/etc` resta. Allo stesso modo arriva sul disco una versione più nuova che è su una
chiavetta.

Se invece la finestra dice che i suoi file sono danneggiati, non si può riparare, e «Continua»
cancella il disco. Si avvia ancora? Allora faccia prima da lì un
[backup](../programs/backup.md) su un’altra chiavetta: dice quali file non è stato possibile
salvare. Poi installi di nuovo OMG OS e riprenda i suoi file dal backup.

[omg-install](../commands/omg-install.md) dice che cosa si può fare nel terminale.
