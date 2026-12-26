<!-- Translated from English page 6cd4b5ca. -->

# Chiavette USB

Apre, espelle, cancella e cifra le chiavette USB collegate.

Ne scelga una nell’elenco e prema uno dei pulsanti sotto:

- **Mostra i file**: apre la chiavetta in [File](files.md)
- **Espelli**: scrive tutto e dice quando la chiavetta si può togliere, o che un programma la
  usa ancora
- **Apri…**: per una chiavetta cifrata, dopo la sua password. Se l’ha cifrata Windows
  (BitLocker), la apre anche la sua chiave di ripristino, e i suoi file si possono solo leggere
- **Password…**: dà un’altra password a una chiavetta cifrata
- **Cancella…**: rifà la chiavetta da capo. **Tutto ciò che contiene va perso.** Chiede un nome
  e il formato

Il formato è FAT32 o exFAT. Ogni dispositivo sa leggere FAT32, ma un file può avere al massimo
4 GB. exFAT accetta file di ogni grandezza, e i dispositivi vecchi non lo conoscono.

Con «Cifrala con una password» nessuno può leggere la chiavetta senza conoscere la password.
OMG OS e Linux possono aprirla, Windows no. **Se dimentica la password, i file sono persi.**

Cancellare non toglie i vecchi file, ma solo ciò che dice dove sono. Chi ha gli strumenti
giusti può ritrovarli, a meno che la chiavetta non fosse già cifrata.

Nel terminale [omg-sticks](../commands/omg-sticks.md) fa la stessa cosa.
