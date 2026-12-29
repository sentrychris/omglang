<!-- Translated from English page ab752edb. -->

# OMG Code

Voor programma’s in OMG en de projecten waar ze bij horen: het zegt al tijdens het schrijven wat
er niet klopt, bouwt programma’s, voert ze uit en loopt ze regel voor regel door.

‘Map openen…’ in het menu ‘Bestand’ opent een project, ‘Nieuw project…’ maakt er een. Links
staan de bestanden. Net als in de
[teksteditor](edit.md) staat een tekst die niet bewaard is er de volgende keer weer.

## Tijdens het schrijven

- `Ctrl+Space`: namen die hier zouden kunnen komen; `Enter` neemt er een, en ze verschijnen ook vanzelf
- `Ctrl+I`: wat de naam bij de cursor is; de aanwijzer die op een naam rust, vraagt hetzelfde
- `F8`, `Shift+F8`: het volgende probleem, het vorige; `Alt+Enter` biedt een oplossing aan
- `Ctrl+Shift+I`: brengt de regels op orde

Een rode lijn onder een woord is een fout, een gele iets om naar te kijken.

## De weg vinden

- `F12`: waar een naam is gemaakt, ook met `Ctrl` en een klik; `Alt+Left` gaat terug
- `Shift+F12`: elke plaats waar hij wordt gebruikt
- `F2`: geeft hem een andere naam, in alle bestanden tegelijk
- `Ctrl+P`: een bestand, met een paar letters van zijn naam
- `Ctrl+Shift+O`, `Ctrl+T`: een naam in dit bestand, in het hele project
- `Ctrl+Shift+F`, `Ctrl+Shift+H`: zoekt een tekst in alle bestanden, vervangt hem daar

## Uitvoeren

- `F5`: voert het programma uit in de debugger; `Ctrl+F5` zonder
- `F7`: bouwt het, als een bestand dat op zichzelf draait
- `Shift+F5`: beëindigt het
- `Ctrl+Shift+U`, `Ctrl+Shift+M`: wat het heeft geschreven, alle problemen

‘Terminal’ in het menu ‘Beeld’ heeft een shell in de map van het project. Bovenaan kiest u welk programma
wordt uitgevoerd: het programma dat u bekijkt, of altijd hetzelfde. ‘Argumenten…’ in het menu ‘Programma’
zijn de woorden achter zijn naam.

## In de debugger

- `F9`: een breakpoint in deze regel; het programma stopt ervoor. Een klik naast het
  regelnummer doet hetzelfde
- `F5`: gaat verder
- `F10`, `F11`, `Shift+F11`: naar de volgende regel, de aanroep in, de procedure uit
- `F6`: stopt waar het is

Terwijl het programma stilstaat, toont de zijbalk zijn variabelen en wie wie heeft aangeroepen, en toont
de aanwijzer op een naam de waarde ervan. `F2` of een dubbelklik op een variabele wijzigt die.
‘Voorwaarde…’ in het menu van een breakpoint laat het alleen soms stoppen, bijvoorbeeld bij `n > 100`. Het
programma stopt ook bij een fout die nergens wordt afgevangen, voordat het eindigt.
[`omg-debug`](../commands/omg-debug.md) doet hetzelfde in een terminal.

## Met git

Kleuren naast de tekst laten zien welke regels nieuw of gewijzigd zijn sinds de laatste commit.
`Ctrl+Shift+G` toont de bestanden die zijn gewijzigd; markeer wat bij elkaar hoort, schrijf wat u hebt
gedaan, en commit met `Ctrl+K` en `Ctrl+Enter`. Het menu ‘Git’ heeft de branches en de geschiedenis, en
verzendt commits naar anderen. Meer staat bij het commando [git](../commands/git.md).
