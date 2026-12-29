<!-- Translated from English page db183d46. -->

# Als er iets misgaat

Wat u kunt proberen, en waar u kunt kijken.

## Een programma antwoordt niet

Na vijf seconden wordt het venster bleek, en een melding vraagt of het moet worden beëindigd. De knop ervan in de balk heeft
‘Programma beëindigen’ in het menu van de rechtermuisknop. De [systeemmonitor](../programs/monitor.md) kan alles beëindigen wat
van u is, en [kill](../commands/kill.md) in de terminal ook. Wat er niet in was opgeslagen is weg; de teksteditor bewaart uw
tekst toch.

## Het bureaublad antwoordt niet

`Ctrl+Alt+Backspace` beëindigt het met alle programma’s erin, en brengt het aanmeldscherm.

## De computer start niet na een update

Start hem nog eens: na een poging die is mislukt, komt het systeem van vóór de update vanzelf terug. Houd de spatiebalk
ingedrukt terwijl de computer start om zelf te kiezen. Start geen van beide, dan [herstelt een USB-stick de schijf](install.md).

## De schijf is vol

Leeg de prullenbak, en kijk met [Schijfruimte](../programs/space.md) wat er groot is. Zolang er niets meer op past, kunnen
programma’s niet opslaan.

## Het geheugen is vol

Programma’s en wat erin openstaat hebben geheugen nodig. Als er weinig over is, zegt een melding dat en
noemt ze het programma dat het meeste heeft: sluit het, of iets van wat erin openstaat. Als er helemaal
niets meer is, beëindigt het systeem het programma dat het meeste heeft, en een melding zegt welk dat was.
De [systeemmonitor](../programs/monitor.md) toont hoeveel elk programma heeft.

## Geen netwerk

De pagina ‘Netwerk’ van de instellingen zegt wat de computer weet. In de terminal:

    cat /proc/net/status

- `card none`: er is geen netwerkkaart, of een die OMG OS niet kent.
- `link down`: kijk naar de kabel.
- Wifi: [omg-wifi](../commands/omg-wifi.md) zegt hoe het ermee staat en wat er het laatst
  misging.
- `state asking`: de router heeft nog geen adres gegeven. Staat hij aan?
- `state taken`: een andere computer heeft het adres dat met de hand is ingetypt.
- Een pagina gaat met haar naam niet open, maar andere wel: de server is weg, niet uw netwerk.
- Anderen kunnen een programma hier niet bereiken: het heeft een regel nodig, zie [Het netwerk](network.md).

## Een apparaat met Bluetooth maakt geen verbinding

Houd de knop voor Bluetooth of de aan-uitknop ingedrukt tot er een lampje knippert: pas dan kunnen
anderen het vinden. Kies daarna ‘Apparaten zoeken’ op de pagina ‘Bluetooth’ van de instellingen.
Dezelfde pagina zegt ook of de adapter van de computer niet werkt, en waarom. Is het apparaat
sindsdien met een andere computer verbonden geweest, kies dan ‘Vergeten…’ en verbind het opnieuw.
Naar het wachtwoord van een versleutelde schijf wordt gevraagd voordat Bluetooth er is: daarvoor
is het toetsenbord van de computer nodig, of een met een kabel.
Een koptelefoon die met een telefoon verbonden is, antwoordt vaak niemand anders: verbreek dat eerst
daar.

## Geen geluid

Is het gedempt? De balk heeft een teken met een luidspreker, en daarin een schuifregelaar voor elk programma. Is er geen teken, dan
is er geen geluidskaart gevonden, of de dienst is gestopt: `service log sound` zegt waarom, en `admin service restart sound` start
hem weer.

## Anderen horen mij niet

Druk op ‘Microfoon proberen’ op de pagina ‘Geluid’ van de instellingen, en praat: het balkje ernaast moet bewegen. Beweegt het
nauwelijks, schuif dan de regelaar erboven naar rechts. Zijn er meer microfoons, kies dan de juiste. Sommige headsets hebben een
eigen schakelaar. Zolang een programma meeluistert, staat er een rode microfoon in de balk aan de rand van het scherm, en een klik
erop zegt welk programma dat is.

## Verkeerde letters

Kies uw toetsenbord op de pagina ‘Toetsenbord’ van de instellingen. Op toetsenborden met twee alfabetten zegt het teken in de balk
welk aan is.

## Een opdracht zegt ‘Permission denied’

Het bestand is van iemand anders. `ls -l` zegt van wie. Voor de bestanden van het systeem zelf is er [admin](../commands/admin.md).

## Iemand moet ernaar kijken

Dit zegt het meest aan iemand die het systeem kent:

    uname -a
    dmesg > kernel.txt
    service > services.txt

Het kan als bestanden worden verstuurd. Lees ze eerst: de namen van uw bestanden en programma’s kunnen erin staan.
