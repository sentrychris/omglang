<!-- Translated from English page 4783ea64. -->

# Impostazioni

Colori, dimensione, tastiera, orologio, suono, rete e persone sono in una sola finestra, che nel menu dei
programmi si chiama Impostazioni.

Ciò che cambia vale subito, e solo per Lei. La rete, l’ora, il firewall e l’elenco delle persone appartengono al
computer, perciò lì il programma chiede la Sua password.

- **È tutto troppo piccolo**: la pagina «Aspetto» lo ingrandisce, fino a tre volte.
- **Difficile da vedere, da sentire o da premere**: la pagina «Accessibilità». Veda
  [Vedere, sentire e usare le mani](access.md).
- **La lingua sbagliata**: la pagina «Lingua». La scrivania cambia subito, un programma al prossimo avvio.
- **Chiaro o scuro**, e un colore o un’immagine per lo sfondo: sempre «Aspetto».
- **Compaiono le lettere sbagliate**: la pagina «Tastiera» ha un elenco di 118 tastiere. Veda
  [Lingue e tastiere](languages.md).
- **L’orologio sbaglia di qualche ora**: scelga il suo luogo alla pagina «Data e ora». Se è sbagliata l’ora stessa,
  la imposta «Imposta data e ora…» nella stessa pagina. Con una rete non serve: lì dei server dicono che ora
  è.
- **Un altro nome per il computer**: la pagina «Questo computer». Altri in rete lo trovano con quel
  nome.
- **Per lavorare qui da un altro computer**: la pagina «Accesso remoto».
- **Altri devono raggiungere un programma qui**: la pagina «Firewall». Veda [La rete](network.md).
- **Una tastiera, un mouse o delle cuffie senza cavo**: la pagina «Bluetooth» li trova e li connette.
- **Niente rete**: veda [Quando qualcosa non va](trouble.md).
- **Lo schermo si blocca** dopo dieci minuti senza un tasto, per chi ha una password. In «Aspetto» non si può
  ancora cambiare: scriva `lock = 30` nel file qui sotto per mezz’ora, o `0` per mai.

Tutto questo è nel file `~/.config/omg/desktop.toml`, che può modificare anche con un editor. Un secondo dopo la
scrivania l’ha visto.
