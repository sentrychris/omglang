<!-- Translated from English page b4959e02. -->

# Spreadsheet

Voor tabellen die zelf rekenen: een begroting, cijfers, uren, wat een reis kost.

Het programma opent en bewaart de bestanden van Microsoft Excel sinds 2007 (`.xlsx`) en van
LibreOffice (`.ods`), en tabellen als platte tekst (`.csv`). ‘Opslaan als PDF…’ in het menu
‘Bestand’ maakt pagina’s die er op elke computer hetzelfde uitzien.

## Formules

Wat met `=` begint, is een formule. De cel toont de uitkomst, en rekent die opnieuw uit als een cel
verandert die de formule gebruikt.

- `=B2*C2`: wat in `B2` staat keer wat in `C2` staat
- `=SUM(B2:B9)`: alle getallen van `B2` tot en met `B9` opgeteld. `Alt+=` schrijft dit voor u
- `=IF(D2>100, "much", "little")`: het een of het ander
- `=Prices!B2`: een cel van het blad ‘Prices’

U hoeft de namen van cellen niet te typen: klik op de cellen terwijl u de formule schrijft, of sleep
over meerdere. Als u de eerste letters van een functie typt, toont een lijst welke er passen.
‘Functie…’ in het menu ‘Invoegen’ heeft ze allemaal en zoekt ze op wat ze doen. Hun namen zijn in
elke taal de Engelse.

Waar men `1,5` schrijft voor anderhalf, staat er een `;` tussen de delen van een functie:
`=ROUND(B2; 2)`.

Een formule die naar een andere plek wordt gekopieerd, gebruikt daar andere cellen: een rij lager
neemt ze die van een rij lager. Een `$` voorkomt dat: `$B$1` is overal `B1`. `F4` zet het er neer.

Wat een cel zegt als ze niet kan worden uitgerekend:

- `#DIV/0!`: er wordt iets door nul gedeeld
- `#NAME?`: zo’n functie of naam bestaat niet
- `#REF!`: de cel die is bedoeld, is verwijderd
- `#VALUE!`: er staat een tekst waar een getal nodig is
- `#N/A`: wat wordt gezocht, is er niet
- `#SPILL!`: de uitkomst heeft meerdere cellen nodig, en een daarvan is niet leeg

## Toetsen

- `Enter`, `Tab`: legt vast wat u typte en gaat verder, naar beneden of opzij; met `Shift` de andere kant op
- `F2`: wijzigt wat in de cel staat; `Escape` laat het zoals het was
- `Alt+Enter`: een nieuwe regel in de cel
- `Ctrl+Enter`: schrijft hetzelfde in alle geselecteerde cellen
- `Ctrl` met een pijltoets: naar het eind van de tabel; met `Shift` wordt alles tot daar geselecteerd
- `Ctrl+Space`, `Shift+Space`: de hele kolom, de hele rij; `Ctrl+A` de tabel
- `Ctrl+D`, `Ctrl+R`: kopieert de eerste cel naar beneden, of opzij
- `Ctrl+Shift+V`: plakt alleen de waarden
- `Ctrl+Z`, `Ctrl+Y`: maakt ongedaan wat u het laatst deed, en doet het opnieuw
- `Ctrl+F`, `F3`: zoekt, en zoekt de volgende; `Ctrl+H` vervangt
- `Ctrl+G`: gaat naar een cel, zoals `C200`
- `Ctrl+Page Down`, `Ctrl+Page Up`: het volgende blad, het vorige
- `Ctrl+1`: alles over hoe cellen eruitzien
- `Ctrl+B`, `Ctrl+I`, `Ctrl+U`: vet, cursief, onderstreept
- `Ctrl++`, `Ctrl+-`: voegt cellen toe, verwijdert cellen
- `Ctrl+;`: de datum van vandaag
- `F6`: van de tabel naar de hulpmiddelen, de formulebalk en de bladen, en terug

## Met de muis

Sleep over cellen om ze te selecteren. Wat ze samen zijn, staat onder in het venster. Sleep het
kleine vierkant op de hoek van de geselecteerde cellen om ermee door te gaan: `1` en `2` worden 3,
4, 5, een formule wordt gekopieerd, een datum gaat dag voor dag verder. Sleep de rand van de
selectie om die te verplaatsen.

Sleep de lijn tussen twee letters bovenaan om een kolom breder te maken. Twee klikken daar maken de
kolom precies zo breed als nodig.

## Sorteren en filters

Het menu ‘Gegevens’ sorteert een tabel op de kolom waarin u staat, of met ‘Sorteren…’ op hoogstens
drie kolommen. ‘Filter’ zet een knop op elke kolom. De lijst daarvan zegt welke rijen worden
getoond, en de andere zijn alleen verborgen: ‘Alle rijen tonen’ brengt ze terug. In de eerste rij
opent `Alt+Down` die lijst. In andere cellen biedt het de teksten aan die al in de kolom staan.

‘Rijen en kolommen in beeld houden’ in het menu ‘Beeld’ houdt vast wat boven en naast de cel staat
waarin u bent, zodat de namen van de kolommen blijven staan als u naar beneden gaat.

## Voorwaardelijke opmaak

Cellen kunnen een kleur krijgen die afhangt van wat erin staat: rood voor alles onder nul, of groen
voor de tien grootste waarden. Selecteer de cellen en kies ‘Nieuw…’ onder ‘Voorwaardelijke opmaak’ in
het menu ‘Opmaak’. Daar zegt u wanneer de opmaak geldt en hoe de cellen er dan uitzien. Als een waarde
verandert, verandert de kleur mee. In hetzelfde menu staan ook:

- ‘Kleuren van de kleinste tot de grootste waarde’: kleine waarden krijgen de ene kleur, grote een
  andere, en de rest een kleur daartussen
- ‘Balken op basis van de waarde’: in elke cel een balk, die langer is naarmate de waarde groter is
- ‘Kleine afbeeldingen’: een pijl, een verkeerslicht of een vlag laat zien hoe groot de waarde is

Met een formule kan de kleur van een andere cel afhangen. Voor de cellen `A2` tot en met `D9` kleurt
`=$C2>100` een hele rij als de waarde in kolom `C` van die rij meer is dan 100. De formule is die voor
de eerste cel, en de andere gebruiken de cellen naast zich, net als bij kopiëren.

‘Alles op dit blad…’ toont ze in een lijst, zodat u ze kunt wijzigen of verwijderen. Als er voor een cel
twee gelden, gaat de bovenste voor; ‘Omhoog verplaatsen’ en ‘Omlaag verplaatsen’ veranderen de volgorde.

## Afdrukken

‘Pagina…’ in het menu ‘Bestand’ heeft het papier, wat boven en onder aan elke pagina staat, en rijen
die op elke pagina terugkomen. ‘Passend op een aantal pagina’s’ maakt daar een brede tabel klein
genoeg voor één pagina. Een blad kan ook gedeeltelijk worden [afgedrukt](print.md): selecteer eerst
cellen, en kies ‘Alleen de geselecteerde cellen’.

## Bestanden van andere programma’s

Andere programma’s kunnen dingen die dit niet kan, zoals grafieken. Als een bestand daar iets van
heeft, noemt een regel boven de tabel ze. Ze zitten nog in het bestand tot u het opslaat.

Als er iets verloren zou gaan, zegt het venster voor het opslaan wat. Sla het dan op onder een
andere naam, en het eerste bestand blijft zoals het is. Een `.csv`-bestand bewaart maar één blad, en
alleen wat de cellen tonen, geen formules en geen kleuren.

Als een `.csv`-bestand er verkeerd uitziet, kies dan ‘Indeling van het tekstbestand…’ in het menu
‘Bestand’. Daar zegt u wat er tussen de kolommen staat, en welke tekens het gebruikt.

## Veilig te openen

Een spreadsheet kan van iedereen komen. Macro’s erin worden nooit uitgevoerd, een formule kan geen
programma’s starten en niets van internet halen, en een formule in een `.csv`-bestand blijft een
tekst. Een link gaat pas open na een vraag die zijn adres toont.

## Na een crash

Wat u niet hebt opgeslagen, wordt om de paar seconden vastgehouden. Als het programma of de computer
stopt, is de spreadsheet er weer als u het programma de volgende keer opent. Sla hem dan op als u
hem wilt houden.

## Wat het nog niet kan

Het tekent geen grafieken, toont geen afbeeldingen, en heeft geen draaitabellen. Regels voor wat er
mag worden getypt, kent het niet. Spreadsheets van voor 2007 (`.xls`) en die met een wachtwoord kunnen
niet worden geopend.
