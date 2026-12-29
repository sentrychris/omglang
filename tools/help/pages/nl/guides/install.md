<!-- Translated from English page a955b7d9. -->

# Installeren

Hoe OMG OS van een stick of een image op een schijf van de computer komt.

OMG OS kan een hele schijf nemen, en dan gaat **alles wat erop staat verloren**. Of het
gebruikt de vrije ruimte van een schijf met Windows of Linux en laat de rest zoals die is.
Beide zijn alleen in virtuele machines geprobeerd en nooit op een echte computer: neem er een
waarvan de schijf verloren mag gaan, of [maak eerst een kopie](files.md) van alle bestanden.

1. Start de computer vanaf de stick of de image.
2. Open „OMG OS installeren” in de starter, of typ `admin omg-install` in de terminal.
3. Kies de schijf. Bij schijven die niet gebruikt kunnen worden, staat waarom. Als er genoeg
   vrije ruimte op is, kiest u of alles erop bewaard moet blijven.
4. Geef de computer een naam, en zeg waar hij staat.
5. Zeg of uw bestanden versleuteld moeten worden. Dan kan niemand ze lezen die de schijf
   meeneemt, en de computer vraagt bij elke start om een wachtwoord. **Als u het vergeet, zijn
   de bestanden verloren.** Dit kan later niet worden veranderd.
6. De laatste vraag laat nog eens zien welke schijf het is, wat verloren gaat en wat blijft, en
   zegt welke woorden u moet typen. Daarvoor wordt niets geschreven.

Daarna schrijft het, leest alles terug en vergelijkt. Haal de stick eruit en start opnieuw. Het
nieuwe systeem vraagt wie het gebruikt.

De schijf heeft twee keer ruimte voor het systeem nodig, omdat een
[update](../commands/omg-update.md) naast het systeem komt dat draait, en ongeveer 150 MB meer.
Computers met een BIOS en met UEFI kunnen het starten, maar niet zolang Secure Boot aan staat:
dat wordt in de setup van de computer uitgezet.

## Naast Windows of Linux

De computer moet met UEFI starten, en op de schijf moet 1 GB of meer zijn dat bij geen enkele
partitie hoort. Daarvoor:

- **Kopieer uw bestanden** naar een andere plek. Een fout in de tabel van een schijf maakt
  alles erop onleesbaar
- **Maak ruimte**: in Windows kan het programma voor schijfbeheer een partitie kleiner maken.
  Laat wat vrijkomt zoals het is
- **Houd de herstelsleutel bij de hand** als Windows zijn schijf versleutelt (BitLocker). Het
  vraagt er daarna misschien om
- **Zet Windows helemaal uit**: houd daarbij Shift ingedrukt. Anders slaapt het alleen, en zijn
  bestanden zijn nog open

Als de computer start, laat OMG OS vijf seconden lang de andere systemen zien, en een cijfer
start er een. Ook het bureaublad kan ermee opnieuw starten, daar waar het wordt uitgezet.
[omg-start](../commands/omg-start.md) verandert de volgorde.

## Een geïnstalleerd systeem start niet meer

Start vanaf de stick, open „OMG OS installeren”, kies de schijf en „Het systeem erop
herstellen”. Dat zet het systeem van de stick naast dat op de schijf. Alles in `/home` en
`/etc` blijft. Een nieuwere versie op een stick komt op dezelfde manier op de schijf.

Zegt het venster in plaats daarvan dat de bestanden ervan beschadigd zijn, dan kan het niet
worden hersteld, en „Doorgaan” wist de schijf. Start het nog? Maak daar dan eerst een
[back-up](../programs/backup.md) op een andere stick: die zegt welke bestanden niet konden
worden bewaard. Installeer daarna OMG OS opnieuw en haal uw bestanden terug uit de back-up.

In [omg-install](../commands/omg-install.md) staat wat er in de terminal kan.
