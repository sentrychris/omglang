<!-- Translated from English page 6cd4b5ca. -->

# Usb-sticks

Opent, wist en versleutelt de usb-sticks die zijn ingestoken, en werpt ze uit.

Kies er een in de lijst en druk op een van de knoppen eronder:

- **Bestanden tonen**: opent de stick in [Bestanden](files.md)
- **Uitwerpen**: schrijft alles en zegt wanneer de stick eruit kan, of dat een programma hem
  nog gebruikt
- **Openen…**: voor een versleutelde stick, na zijn wachtwoord. Heeft Windows hem versleuteld
  (BitLocker), dan opent ook zijn herstelsleutel hem, en zijn bestanden kunnen alleen worden
  gelezen
- **Wachtwoord…**: geeft een versleutelde stick een ander wachtwoord
- **Wissen…**: maakt de stick nieuw. **Alles wat erop staat, gaat verloren.** Er wordt gevraagd
  naar een naam en naar het formaat

Het formaat is FAT32 of exFAT. Elk apparaat kan FAT32 lezen, maar een bestand kan er hoogstens
4 GB groot zijn. exFAT neemt bestanden van elke grootte, en oude apparaten kennen het niet.

Met „Hem versleutelen met een wachtwoord” kan niemand de stick lezen die het wachtwoord niet
kent. OMG OS en Linux kunnen hem openen, Windows niet. **Als u het wachtwoord vergeet, zijn de
bestanden verloren.**

Wissen verwijdert de oude bestanden niet, alleen wat zegt waar ze staan. Met het juiste
gereedschap kan iemand ze vinden, tenzij de stick daarvoor al versleuteld was.

In de terminal doet [omg-sticks](../commands/omg-sticks.md) hetzelfde.
