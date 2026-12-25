<!-- Translated from English page fcaf536f. -->

# Teksteditor

Voor brieven en notities, en voor programma’s.

Hij vraagt nooit of er bewaard moet worden als u het venster sluit: een tekst die niet
bewaard is, staat er de volgende keer weer, met een punt voor zijn naam, ook na een crash.
Het bestand zelf verandert pas als u het bewaart met `Ctrl+S`.

## Toetsen

- `Ctrl+N`, `Ctrl+O`, `Ctrl+S`: een nieuwe tekst, opent er een, bewaart hem
- `Ctrl+Shift+S`: bewaart hem onder een andere naam
- `Ctrl+P`: [drukt](print.md) hem af, bewaard of niet
- `Ctrl+W`: sluit deze tekst; `Ctrl+Page Up`, `Ctrl+Page Down` gaan naar de andere
- `Ctrl+F`, `F3`: zoekt, en zoekt de volgende; `Ctrl+H` vervangt
- `Ctrl+G`: gaat naar een regel
- `Tab`, `Shift+Tab`: schuift de geselecteerde regels naar rechts, naar links
- `Ctrl+D`: de regel nog een keer; `Ctrl+Shift+K` verwijdert hem
- `Alt+Up`, `Alt+Down`: verplaatst de regel
- `Ctrl++`, `Ctrl+-`: groter, kleiner

## Voor programma’s

- `F5`: voert het uit; `Ctrl+F5` met woorden achter zijn naam; `Shift+F5` stopt het
- `F6`: bouwt het
- `F7`: controleert het, en `F8` gaat naar de volgende fout; bewaren controleert het ook
- `Ctrl+Shift+I`: brengt het op orde
- `Ctrl+/`: maakt van de regels commentaar, of juist niet
- `Ctrl+B`: naar het andere haakje

Waarnaar u zoekt, is een patroon: `.` is elke letter, `[0-9]+` een getal en `\.` een punt.

## Bestanden van oudere computers

Een ouder programma schrijft soms een andere tekenset dan UTF-8, zoals Windows-1251. De
editor zoekt uit welke, laat die onderaan zien en slaat het bestand weer zo op. Kloppen de
letters niet, kies dan ‘Tekens’ in het menu ‘Bestand’, en daar de set waarin ze kloppen.
