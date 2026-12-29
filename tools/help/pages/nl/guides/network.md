<!-- Translated from English page 1267be56. -->

# Het netwerk

Hoe de computer op het netwerk komt, en wie hem mag bellen.

Met een kabel naar een router hoeft u niets te doen: de router geeft de computer een adres. Zonder kabel is er wifi, met
de kaarten en adapters die OMG OS kent.

- De pagina ‘Netwerk’ van de [instellingen](../programs/settings.md) toont hoe de computer is verbonden. Daar geeft u hem ook met de
  hand een adres, als iemand u dat heeft gezegd.
- De [webbrowser](../programs/browser.md) opent pagina’s.
- Als het niet werkt, zie [Als er iets misgaat](trouble.md).

## Draadloze netwerken

Met een kaart of adapter voor wifi die OMG OS kent, staat er een teken in de balk. Een klik erop toont de netwerken die hier zijn; kies
het uwe, typ het wachtwoord, en de computer maakt voortaan vanzelf verbinding. ‘Vergeten’ laat hem het netwerk en het wachtwoord
vergeten. De pagina ‘Netwerk’ van de instellingen heeft dezelfde lijst, en in de terminal is het [omg-wifi](../commands/omg-wifi.md).

- De computer kent tot nu toe twee soorten: de Intel Wireless-AC 9461, 9462 en 9560, AX101, AX201 en AX211 in laptops met een
  Intel-processor van de 10e tot en met de 14e generatie en de AX200 en AX210 in elke computer, en adapters voor USB met de chip MT7601U. **Een echte 9461 heeft tot nu toe met één netwerk verbinding gemaakt**, de hotspot
  van een telefoon; niemand heeft een adapter voor USB geprobeerd. Laat ons alstublieft weten hoe het met de uwe ging.
- Beide hebben een bestand van hun maker nodig. OMG OS heeft het, dus u hoeft niets te doen.
- WPA2 en WPA3 met een wachtwoord werken, en netwerken zonder wachtwoord ook. Die van bedrijven, waar ieder een naam en een wachtwoord heeft,
  nog niet, en WEP nooit: het beschermt niets.
- Als er ook een kabel in de computer zit, wordt de kabel gebruikt.

**Het wachtwoord klopt, en de computer komt er niet in.** Vink ‘Wachtwoord tonen’ aan en kijk ernaar. ‘Toetsenbord’ ernaast zegt welke
toetsen de computer denkt dat u hebt: op een ander toetsenbord zitten `@`, `"` en `#` ergens anders. Sommige netwerken, in flats en hotels,
laten alleen apparaten toe die ze kennen. De pagina ‘Netwerk’ van de instellingen toont het MAC-adres dat u daar invoert, in hun app of
op hun pagina.

## Wie er mag bellen

Andere computers kunnen niets met deze beginnen: iedereen wordt afgewezen, en alleen een ping uit hetzelfde netwerk krijgt antwoord. Dat maakt
niet uit voor wat u zelf begint, zoals een pagina openen.

Een programma dat anderen moeten bereiken, heeft een regel nodig. Dit programma, `hello.omg`, antwoordt elke webbrowser met een regel tekst:

    ;;;omg
    alloc door := tcp_listen("0.0.0.0", 8000)
    loop true {
        alloc caller := tcp_accept(door)
        tcp_write(caller, string_bytes("HTTP/1.0 200 OK\r\n\r\nHello\n"))
        tcp_close(caller)
    }

Start het met `omg hello.omg`. De pagina ‘Firewall’ van de instellingen heeft de knop ‘Toevoegen…’: kies ‘Een andere poort’ en typ 8000. In een
tweede terminal is het

    admin firewall allow tcp 8000 from network

Andere computers in huis vinden het nu op `http://ADDRESS:8000`, met het adres dat de pagina ‘Netwerk’ van de instellingen toont.

De pagina somt de regels op, en daaronder wie hier een programma wilde bereiken en werd afgewezen; de opdracht is [firewall](../commands/firewall.md).
`admin firewall remove 1` haalt de eerste regel weer weg.

Om u op deze computer aan te melden vanaf een andere, of om bestanden te kopiëren, zet u ‘Anderen kunnen zich hier aanmelden’ aan op de pagina ‘Op
afstand aanmelden’ van de instellingen. Dat opent ook de firewall daarvoor, en zegt wat u op de andere computer moet typen. Zie ook
[sshd](../commands/sshd.md).
