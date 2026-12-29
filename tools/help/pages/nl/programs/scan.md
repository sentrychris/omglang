<!-- Translated from English page 72336665. -->

# Scannen

Scant pagina’s met een scanner in uw netwerk of aan USB, en slaat ze op als pdf of als afbeeldingen.

1. Leg een pagina op de glasplaat, of een stapel in de invoer
2. Klik op ‘Scannen’, of druk op `Enter`
3. Doe dat nog eens voor meer pagina’s
4. Klik op ‘Opslaan…’, of druk op `Ctrl+S`

- ‘Scanner’: een scanner die gevonden wordt, komt vanzelf in de lijst
- ‘Vanaf’: de glasplaat of de invoer. Zodra er papier in de invoer ligt, is die gekozen, tenzij u iets
  anders hebt gekozen
- ‘Resolutie’: hoe fijn het wordt. 300 dpi is goed voor brieven, 600 voor foto’s. Meer maakt de bestanden
  veel groter
- ‘Papier’: hoe groot de pagina is. ‘Helemaal’ is alles waar de scanner bij kan

## De pagina’s

De knoppen onder een pagina draaien haar, zetten haar op een andere plaats tussen de andere, of halen haar
weg.

- `Page Up`, `Page Down`: de pagina’s, als de pagina het toetsenbord heeft
- `Ctrl+L`, `Ctrl+R`: draait de pagina naar links of naar rechts
- `Delete`: haalt de pagina weg

In een pdf zitten alle pagina’s in één bestand. Als JPEG of PNG wordt elke pagina een afbeelding, en meer
afbeeldingen krijgen nummers. Dat kiest u waar u de naam schrijft.

`Escape` stopt de scanner. Als die niet scant, sluit het het venster, en vraagt eerst of er pagina’s zijn
die u niet hebt opgeslagen.

## De woorden

‘De woorden kunnen worden gezocht’ is aangevinkt. De woorden op elke pagina worden gelezen als
die gescand is, en opgeslagen in de pdf, waar niemand ze ziet. Zo vindt u de brief later terug
op wat erin staat, kunt u eruit kopiëren en kunt u hem laten voorlezen. Een pagina die verkeerd
om in de scanner lag, wordt gedraaid.

Dit gebeurt op uw computer. Er wordt niets ergens heen gestuurd. Handschrift wordt niet gelezen,
en in JPEG- en PNG-afbeeldingen is geen plaats voor woorden.

## Kopieën

‘Afdrukken…’ of `Ctrl+P` geeft de pagina’s aan het venster dat [afdrukt](print.md). Daar kiest u de
printer en hoeveel kopieën het worden. Pagina’s die aan twee kanten zijn gescand, worden aan twee kanten
afgedrukt, als de printer dat kan. De pagina’s hoeven daarvoor niet te zijn opgeslagen.

## Een scanner die een wachtwoord wil

Dan vraagt een dialoog erom. Veel scanners willen alleen een wachtwoord en geen naam. Het venster vergeet
het als u het sluit, en het wordt nergens opgeschreven. Zegt de dialoog dat anderen het wachtwoord zouden
kunnen lezen, dan versleutelt de scanner niet wat hem gestuurd wordt. Neem er dan een dat verder niets opent.

Als het venster vraagt of een scanner nog dezelfde is, toont die een ander certificaat dan eerst. Dat klopt
als hij opnieuw is ingesteld. Heeft niemand dat gedaan, vraag het dan aan wie voor het netwerk zorgt.

## Als er geen scanner gevonden wordt

Het werkt met scanners die ‘AirPrint’ of ‘Mopria’ op hun doos hebben, zoals veel printers met een scanner.
Die een eigen stuurprogramma nodig hebben, werken niet.

- Staat hij aan, en in hetzelfde netwerk als deze computer?
- ‘Een scanner toevoegen…’ neemt zijn adres. De scanner toont het in zijn menu, meestal onder ‘Netwerk’
- Aan een USB-kabel kan het een paar seconden duren tot hij er is

In de terminal zijn er de opdrachten [scan](../commands/scan.md) en
[scanners](../commands/scanners.md). [ocr](../commands/ocr.md) leest afbeeldingen die u al hebt.
