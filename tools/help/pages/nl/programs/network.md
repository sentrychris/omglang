<!-- Translated from English page 4c6983a3. -->

# Netwerkmappen

Opent mappen van andere computers: van Windows, van een NAS, en van computers met SSH.

Het somt de computers in uw netwerk op die mappen voor anderen hebben. Twee klikken op een ervan tonen zijn
mappen, en twee klikken op een map openen haar. Dan toont de [bestandsbeheerder](files.md) haar, en elk
programma kan daar bestanden openen en opslaan. In de bestandsbeheerder staat ze links, en ‘Netwerkmappen…’
in zijn menu ‘Ga naar’ opent dit venster.

- Een computer die niet in de lijst staat, kunt u openen met zijn adres, zoals `smb://nas/photos` of
  `sftp://ada@nas/srv/music`
- De eerste keer toont een computer met SSH zijn sleutel. Vergelijk hem met die de computer zelf toont. Het
  wordt u maar één keer gevraagd
- ‘Als gast’: zonder naam, waar de andere computer dat toestaat
- ‘Uit de lijst halen’: vergeet een adres dat u eerder hebt geopend

Uw wachtwoord wordt nergens bewaard: als dit venster eenmaal gesloten is, wordt er voor de volgende map weer
om gevraagd. Als u zich afmeldt, worden alle mappen gesloten.

## Als iets niet werkt

- **Er wordt niemand gevonden**: veel computers zeggen niet dat ze er zijn. Probeer het adres
- **De naam of het wachtwoord klopt niet**: wat telt is uw naam op de andere computer. Bij Windows is dat
  vaak het mailadres van uw account daar
- **Hij kent alleen het oude SMB 1**: die weg is niet veilig, en wordt hier niet aangeboden. Vaak kan in de
  instellingen van de andere computer een nieuwere gekozen worden
- **Hij antwoordt niet meer**: programma’s krijgen na een paar seconden een fout. De map werkt weer als de
  computer terug is

Van hieruit kunnen nog geen mappen gedeeld worden. Met SSH kunnen andere computers bij de uwe: zie
[sshd](../commands/sshd.md). In een terminal is er [omg-folder](../commands/omg-folder.md).
