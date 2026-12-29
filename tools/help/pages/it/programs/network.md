<!-- Translated from English page 4c6983a3. -->

# Cartelle di rete

Apre cartelle di altri computer: di Windows, di un NAS, e di computer con SSH.

Elenca i computer della sua rete che hanno cartelle per gli altri. Due clic su uno mostrano le sue
cartelle, e due clic su una cartella la aprono. Allora la mostra il [gestore dei file](files.md), e ogni
programma può aprirvi e salvarvi file. Nel gestore dei file sta a sinistra, e «Cartelle di rete…» nel
suo menu «Vai» apre questa finestra.

- Un computer che non è nell’elenco si può aprire con il suo indirizzo, come `smb://nas/photos` o
  `sftp://ada@nas/srv/music`
- La prima volta un computer con SSH mostra la sua chiave. La confronti con quella che mostra il computer
  stesso. Le viene chiesto una volta sola
- «Come ospite»: senza un nome, dove l’altro computer lo permette
- «Togli dall’elenco»: dimentica un indirizzo che ha aperto in passato

La sua password non viene conservata da nessuna parte: una volta chiusa questa finestra, viene richiesta
per la cartella seguente. Quando esce, tutte le cartelle vengono chiuse.

## Quando qualcosa non funziona

- **Non si trova nessuno**: molti computer non dicono di esserci. Provi con l’indirizzo
- **Il nome o la password non sono giusti**: conta il suo nome sull’altro computer. Per Windows è spesso
  l’indirizzo e-mail del suo account lì
- **Conosce solo il vecchio SMB 1**: quella via non è sicura, e qui non viene offerta. Spesso se ne può
  scegliere una più nuova nelle impostazioni dell’altro computer
- **Non risponde più**: i programmi ricevono un errore dopo qualche secondo. La cartella funziona di nuovo
  quando il computer è tornato

Da qui non si possono ancora condividere cartelle. Con SSH altri computer possono raggiungere le sue: vedi
[sshd](../commands/sshd.md). In un terminale c’è [omg-folder](../commands/omg-folder.md).
