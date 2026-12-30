<!-- Translated from English page 04d210e5. -->

# Documenten

Toont pdf-bestanden: boeken, formulieren, dia’s, alles wat gemaakt is om er overal hetzelfde uit te zien.

- `Page Down`, `Page Up` of het wieltje: verder, terug; `Ctrl+Page Down` een hele pagina
- `Ctrl+Home`, `Ctrl+End`: de eerste pagina, de laatste
- `Ctrl+G`: naar een pagina, met haar nummer
- `Ctrl++`, `Ctrl+-` of het wieltje met `Ctrl`: groter, kleiner
- `Ctrl+1`: de hele pagina; `Ctrl+2`: zo breed als het venster; `Ctrl+0`: als op papier
- `Ctrl+R`: draait de pagina’s. Het bestand blijft zoals het is
- `F9`: de inhoudsopgave en kleine afbeeldingen van alle pagina’s, aan de zijkant
- `Ctrl+F`: vindt woorden; `F3` de volgende plek, `Shift+F3` de vorige
- `Ctrl+C`: kopieert de woorden die u met de muis hebt gemarkeerd
- `Alt+Left`: terug naar waar u was voor u een link volgde
- `F5`: een presentatie, de ene pagina na de andere op het hele scherm; `Escape` beëindigt haar
- `Ctrl+P`: drukt het af, zie [Afdrukken](print.md)
- `Ctrl+H`, `Ctrl+U`, `Ctrl+K`: markeert de woorden die u hebt geselecteerd, onderstreept ze, haalt ze door
- `Ctrl+S`: slaat op wat u hebt ingevuld of geschreven; `Ctrl+Shift+S` slaat een kopie op

Elk document opent op de pagina waar u het verliet. Als zijn bestand verandert, toont het venster het
nieuwe.

Een vergrendeld document vraagt om zijn wachtwoord. Het venster bewaart het niet.

## Formulieren

Waar u iets kunt invullen, is de pagina lichtblauw. Klik daar, of ga van veld naar veld met `Tab`. `Space`
vinkt een vakje aan, `Enter` beëindigt een regel. `Ctrl+Z` maakt ongedaan wat u het laatst deed.

Er staat niets in het bestand tot u het opslaat. Het venster vraagt het u voor het sluit met iets dat niet
is opgeslagen. U kunt een formulier ook afdrukken zonder het op te slaan.

Getallen en datums zien eruit zoals de maker ze wil. Schrijf ze zoals u wilt: het venster zegt wat er mis
is als het er een niet kan lezen. Gewone sommen worden uitgerekend terwijl u typt. Als een formulier
andere heeft, zegt het venster dat u ze zelf moet invullen.

Een knop die een formulier over het internet verstuurt, doet hier niets. Sla het formulier op en verstuur
het bestand.

Als iemand het document heeft ondertekend, vraagt het venster het u voor de eerste wijziging, omdat de
handtekening daarna misschien niet meer telt. Sommige makers staan niet toe dat hun formulieren worden
ingevuld; het venster zegt dat dan.

## Notities

Selecteer woorden met de muis en druk op `Ctrl+H`. De knop met de pen heeft meer: een blaadje met een
notitie, woorden die u op de pagina schrijft, en tekenen. Hij verandert ook de kleuren. Klik op een
notitie om haar te kiezen, en druk op `Enter` om haar te lezen of op `Delete` om haar te verwijderen.

Een lijst van alle notities staat aan de zijkant. Ze blijven in het document als u het opslaat, zodat
anderen ze ook zien.

## Gescande pagina’s

Een gescande pagina is een afbeelding. Het venster leest de woorden erin, even nadat u bij de
pagina bent gekomen. Dan kunt u ze selecteren en kopiëren, en de schermlezer spreekt ze uit. Als
u iets zoekt, worden alle pagina’s gelezen, wat een of twee seconden per pagina duurt.

‘Gescande pagina’s doorzoekbaar maken’ in het menu ‘Pagina’s’ schrijft deze woorden in het
document, waar niemand ze ziet, zodat andere programma’s ze ook vinden. Sla het op om ze te
bewaren.

Drukwerk wordt gelezen, handschrift niet. In slechte kopieën zitten fouten: vergelijk namen en
getallen met de afbeelding.

## Pagina’s

`F9` toont kleine afbeeldingen van alle pagina’s, en in het menu ‘Pagina’s’ staat wat u ermee kunt doen.
Kies er een met een klik, meer met `Ctrl` of `Shift`, en draai, verplaats of verwijder ze. U kunt ze ook
met de muis naar een andere plaats slepen, of op `Alt+Up`, `Alt+Down` en `Delete` drukken. `Ctrl+Z` maakt
het ongedaan.

‘Een ander document invoegen…’ zet alle pagina’s van een ander PDF-bestand achter die u hebt gekozen. ‘Deze
pagina’s opslaan als…’ maakt er een eigen document van.

Als u opslaat, zijn verwijderde pagina’s uit het bestand verdwenen, met alles wat erop stond.

De pagina’s van een document dat iemand heeft ondertekend, moeten blijven zoals ze zijn. U kunt er toch een
paar als eigen document opslaan, zonder de handtekening.

## Ondertekenen

‘Ondertekenen…’ in het menu ‘Bestand’ zet uw handtekening in het document. Klik waar ze hoort, of druk op
`Enter`. De eerste keer maakt u uw handtekening: een naam en een wachtwoord. Als een
certificaatautoriteit u er een als bestand heeft gegeven (`.p12` of `.pfx`), gebruik dan die. Bewaar er
een kopie van, en het wachtwoord: niemand kan ze u teruggeven.

Als iemand een document heeft ondertekend, zegt een regel boven de pagina wie, en of de handtekening
klopt. Achter ‘Handtekeningen…’ ziet u wanneer het is ondertekend, wat daarna is gewijzigd, en het
document zoals het toen was.

Iedereen kan elke naam in een handtekening schrijven. Elke handtekening heeft een nummer: vraag de
persoon ernaar, bijvoorbeeld per telefoon, en vergelijk de twee. Zeg dan dat u deze handtekening kent. Of
iemand zijn handtekening heeft ingetrokken, wordt niet gecontroleerd.

Een dienst op internet kan bevestigen wanneer u hebt ondertekend, zodat anderen uw klok niet hoeven te
geloven. Kruis ‘De tijd door een dienst laten bevestigen’ aan en schrijf eronder zijn adres, zoals de
certificaatautoriteit het noemt. De dienst krijgt een getal en komt niets over het document te weten.

Sommige documenten leggen vast welke velden na een handtekening moeten blijven zoals ze zijn. Het venster
zegt het voordat u ondertekent, en daarna kan niemand die velden hier nog wijzigen.

## Veilig te openen

Een document kan van iedereen komen. Niets erin wordt ooit uitgevoerd, en een dat beschadigd is of gemaakt
om schade te doen, kan het venster niet meesleuren. Een link naar het web opent pas na een vraag die zijn
adres toont.

## Wat het nog niet kan

Het verandert niet wat er op de pagina’s staat. Sleutels op kaarten kunnen niet worden gebruikt om te
ondertekenen.

In een terminal schrijft [pdftotext](../commands/pdftotext.md) de tekst van een document, zegt
[pdfinfo](../commands/pdfinfo.md) wat erover bekend is, en maakt
[pdftoppm](../commands/pdftoppm.md) afbeeldingen van zijn pagina’s.
[pdfunite](../commands/pdfunite.md) voegt documenten samen, en
[pdfseparate](../commands/pdfseparate.md) haalt er een uit elkaar. [ocr](../commands/ocr.md)
leest gescande pagina’s.
