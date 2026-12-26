<!-- Translated from English page 87373059. -->

# Persone e password

Più persone possono usare il computer, ognuna con i propri file, le proprie impostazioni e i
propri programmi.

La prima si crea quando il sistema si avvia per la prima volta. Quella persona può
modificare il sistema. Altre si aggiungono alla pagina «Persone» delle
[impostazioni](../programs/settings.md), dove si dice anche chi altro può farlo.

- Nessuno può leggere i file degli altri, a meno che non lo permettano: vedi
  [chmod](../commands/chmod.md).
- La password si cambia nella stessa pagina, o con [passwd](../commands/passwd.md).
- Un computer con una sola persona senza password si avvia senza chiedere nulla.
- Il tasto con il logo e `L` bloccano lo schermo. Si blocca da solo dopo dieci minuti, se
  c’è una password.

## Per tutto il sistema

Installare il sistema, i servizi e i file degli altri richiedono più permessi di quelli del
lavoro di ogni giorno. Allora i programmi chiedono la **Sua** password, che vale solo per
quella volta. Nel terminale lo fa il comando [admin](../commands/admin.md):

    admin service restart sound

Scriva la password solo quando ha appena chiesto qualcosa che ne ha bisogno.

## Una password dimenticata

Chi può modificare il sistema può dargliene una nuova, alla pagina «Persone». Se non c’è
nessun altro, i file sul disco si raggiungono solo da un altro sistema: dalla schermata di
accesso non c’è modo di aggirare la password.
