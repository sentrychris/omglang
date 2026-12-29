<!-- Translated from English page 037999ab. -->

# Bestanden en mappen

Wat u maakt staat in uw persoonlijke map, en het programma Bestanden laat die zien.

Iedereen heeft er een: `/home/ada` is van Ada, en niemand anders kan erin kijken. In de terminal staat `~` ervoor.
Nieuwe teksten, afbeeldingen van het scherm en wat u uitpakt staan daar ook.

- **Iets vinden**: `Ctrl+F` in [Bestanden](../programs/files.md) zoekt namen in de map die open is en in alle mappen
  daaronder. ‘Ook in bestanden zoeken’ in het menu Beeld zoekt teksten op wat erin staat.
- **Iets terughalen**: wat u weggooit staat in de prullenbak, links in Bestanden, tot u die leegt. Sleep het eruit, of
  kies met de rechtermuisknop ‘Terugzetten’. `Ctrl+Z` maakt het laatste wat u deed ongedaan.
- **Een ander programma kiezen** voor een soort bestand: rechtermuisknop, ‘Openen met’, ‘Een ander programma’ en ‘Voor
  dit soort bestand altijd gebruiken’.
- **Een archief uitpakken** (`.zip`, `.tar.gz` en andere): twee klikken erop, of ‘Hier uitpakken’. ‘Comprimeren’
  maakt er een.
- **Ruimte maken**: [Schijfruimte](../programs/space.md) laat zien wat de meeste ruimte inneemt. Wat in de prullenbak
  zit neemt ruimte in tot die wordt geleegd.

## Usb-sticks

Een usb-stick is er een ogenblik nadat hij is ingestoken: Bestanden laat hem links zien, en
zijn bestanden staan in `/media`. Voor u hem eruit trekt, klikt u daar met de rechterknop op
zijn naam en kiest u „Uitwerpen”: een bericht zegt wanneer alles is geschreven.

Sticks en geheugenkaarten hebben FAT32 of exFAT, en die worden gelezen en geschreven. Bestanden van
Windows (NTFS) en Linux (ext4, btrfs, XFS) kunnen alleen worden gelezen. Die van Windows kunnen worden
gewijzigd nadat u „Wijzigingen toestaan...” hebt gekozen in hetzelfde menu als „Uitwerpen”. Als een
stick versleuteld is, vraagt het bureaublad naar zijn wachtwoord.

[Usb-sticks](../programs/sticks.md) wist een stick en versleutelt hem.

## Camera’s en telefoons

Sluit het apparaat aan met een USB-kabel en kies "Bestanden erop tonen" in de melding die
verschijnt, of de naam links in Bestanden. Een telefoon moet ontgrendeld zijn en vraagt waar de
kabel voor is: kies het overzetten van bestanden, hoe uw telefoon dat ook noemt. Kopieer uw foto’s
van daar naar uw eigen map, zoals alle andere bestanden.

De foto’s van de meeste camera’s en telefoons staan in de map `DCIM`. Telefoons nemen ook bestanden
aan, de meeste camera’s niet. Hebt u iets naar een telefoon gekopieerd, kies dan "Uitwerpen" in het
menu van de naam voordat u hem loskoppelt.

Op deze apparaten is geen prullenbak: het programma vraagt het eerst voordat het daar iets
definitief verwijdert.

## Back-ups

Een schijf kan stukgaan en een computer kan worden gestolen. [Back-ups](../programs/backup.md)
bewaart oudere versies van uw bestanden op een stick, ook vanzelf telkens als de stick wordt
ingestoken, en haalt losse bestanden terug.

## Verborgen bestanden

Namen die met een punt beginnen worden weggelaten. Programma’s bewaren er hun instellingen in, de meeste in
`~/.config`. `Ctrl+H` laat ze zien.

## In de terminal

[ls](../commands/ls.md) laat zien wat er in een map staat, [cp](../commands/cp.md) kopieert, [mv](../commands/mv.md)
verplaatst en hernoemt, [find](../commands/find.md) zoekt bestanden en [grep](../commands/grep.md) woorden daarin.
[rm](../commands/rm.md) verwijdert meteen: het kent de prullenbak niet.
