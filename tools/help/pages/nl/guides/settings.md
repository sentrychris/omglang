<!-- Translated from English page 4783ea64. -->

# Instellingen

Kleuren, grootte, toetsenbord, klok, geluid, netwerk en mensen zitten in één venster, dat in de starter Instellingen
heet.

Wat u verandert geldt meteen, en alleen voor u. Het netwerk, de tijd, de firewall en de lijst van mensen horen bij de
computer, daarom vraagt het programma daar om uw wachtwoord.

- **Alles is te klein**: de pagina ‘Uiterlijk’ maakt het groter, tot drie keer.
- **Moeilijk te zien, te horen of in te drukken**: de pagina ‘Toegankelijkheid’. Zie
  [Zien, horen en handen](access.md).
- **De verkeerde taal**: de pagina ‘Taal’. Het bureaublad verandert meteen, een programma als het opnieuw wordt gestart.
- **Licht of donker**, en een kleur of een afbeelding voor de achtergrond: ook ‘Uiterlijk’.
- **De verkeerde letters** verschijnen: de pagina ‘Toetsenbord’ heeft een lijst van 118 toetsenborden. Zie
  [Talen en toetsenborden](languages.md).
- **De klok loopt uren verkeerd**: kies uw plaats op de pagina ‘Datum en tijd’. Als de tijd zelf verkeerd is, zet
  ‘Datum en tijd instellen…’ op dezelfde pagina hem goed. Met een netwerk is dat niet nodig: daar zeggen servers hoe laat
  het is.
- **Een andere naam voor de computer**: de pagina ‘Deze computer’. Anderen op het netwerk vinden hem onder die
  naam.
- **Hier werken vanaf een andere computer**: de pagina ‘Op afstand aanmelden’.
- **Anderen moeten een programma hier bereiken**: de pagina ‘Firewall’. Zie [Het netwerk](network.md).
- **Een toetsenbord, muis of koptelefoon zonder kabel**: de pagina ‘Bluetooth’ vindt en verbindt die.
- **Geen netwerk**: zie [Als er iets misgaat](trouble.md).
- **Het scherm wordt vergrendeld** na tien minuten zonder toets, voor mensen met een wachtwoord. In ‘Uiterlijk’ kunt u
  dat nog niet veranderen: schrijf `lock = 30` in het bestand hieronder voor een half uur, of `0` voor nooit.

Dat alles staat in het bestand `~/.config/omg/desktop.toml`, dat u ook met een editor kunt veranderen. Een seconde later
heeft het bureaublad het gezien.
