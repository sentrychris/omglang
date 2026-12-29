<!-- Translated from English page 1267be56. -->

# Das Netzwerk

Wie der Computer ins Netzwerk kommt und wer ihn anrufen darf.

Mit einem Kabel zum Router ist nichts zu tun: Der Router gibt dem Computer eine Adresse. Ohne Kabel
gibt es WLAN, mit den Karten und Adaptern, die OMG OS kennt.

- Die Seite „Netzwerk“ der [Einstellungen](../programs/settings.md) zeigt, wie der Computer
  verbunden ist. Dort geben Sie ihm auch eine Adresse von Hand, falls Ihnen das jemand gesagt hat.
- Der [Webbrowser](../programs/browser.md) öffnet Seiten.
- Wenn es nicht funktioniert, lesen Sie [Wenn etwas schiefgeht](trouble.md).

## Drahtlose Netzwerke

Mit einer Karte oder einem Adapter für WLAN, die OMG OS kennt, ist ein Zeichen in der Leiste. Ein Klick
darauf zeigt die Netzwerke, die es hier gibt; wählen Sie Ihres, tippen Sie sein Passwort ein, und der
Computer verbindet sich von da an von selbst. „Vergessen“ lässt ihn das Netzwerk und das Passwort
vergessen. Die Seite „Netzwerk“ der Einstellungen hat dieselbe Liste, und im Terminal ist es [omg-wifi](../commands/omg-wifi.md).

- Der Computer kennt bisher zwei Arten: Intel Wireless-AC 9461, 9462 und 9560, AX101, AX201 und AX211 in Notebooks
  mit einem Intel-Prozessor der 10. bis 14. Generation sowie die AX200 und AX210 in jedem Computer, und Adapter für USB mit dem Chip MT7601U. **Eine echte 9461 hat sich
  bisher mit einem Netzwerk verbunden**, dem Hotspot eines Telefons; einen Adapter für USB hat noch niemand
  ausprobiert. Bitte sagen Sie uns, wie es mit Ihrem ging.
- Beide brauchen eine Datei ihres Herstellers. OMG OS hat sie, es ist also nichts zu tun.
- WPA2 und WPA3 mit einem Passwort funktionieren, und Netzwerke ohne eines. Die von Firmen, in denen jeder
  einen Namen und ein Passwort hat, noch nicht, und WEP nie: Es schützt nichts.
- Wenn auch ein Kabel im Computer steckt, wird das Kabel benutzt.

**Das Passwort stimmt, und der Computer kommt nicht hinein.** Haken Sie „Passwort zeigen“ an und sehen Sie
es sich an. „Tastatur“ daneben sagt, welche Tasten der Computer bei Ihnen vermutet: Auf einer anderen
Tastatur sind `@`, `"` und `#` woanders. Manche Netzwerke, in Wohnblocks und Hotels, lassen nur Geräte
hinein, die sie kennen. Die Seite „Netzwerk“ der Einstellungen zeigt die MAC-Adresse, die Sie dort in der App
oder auf der Seite eingeben.

## Wer anrufen darf

Andere Computer können mit diesem nichts anfangen: Alle werden abgewiesen, und nur ein Ping aus demselben
Netzwerk wird beantwortet. Für das, was Sie selbst beginnen, etwa eine Seite zu öffnen, spielt das keine Rolle.

Ein Programm, das andere erreichen sollen, braucht eine Regel. Dieses, `hello.omg`, antwortet jedem Webbrowser
mit einer Zeile:

    ;;;omg
    alloc door := tcp_listen("0.0.0.0", 8000)
    loop true {
        alloc caller := tcp_accept(door)
        tcp_write(caller, string_bytes("HTTP/1.0 200 OK\r\n\r\nHello\n"))
        tcp_close(caller)
    }

Starten Sie es mit `omg hello.omg`. Die Seite „Firewall“ der Einstellungen hat den Knopf „Hinzufügen …“: Wählen Sie
„Ein anderer Port“ und tippen Sie 8000. In einem zweiten Terminal ist es

    admin firewall allow tcp 8000 from network

Andere Computer im Haus finden es jetzt unter `http://ADDRESS:8000`, mit der Adresse, die die Seite „Netzwerk“ der
Einstellungen zeigt.

Die Seite zählt die Regeln auf, und darunter, wer hier ein Programm erreichen wollte und abgewiesen wurde; der Befehl
heißt [firewall](../commands/firewall.md). `admin firewall remove 1` nimmt die erste Regel wieder weg.

Um sich an diesem Computer von einem anderen aus anzumelden oder Dateien zu kopieren, schalten Sie auf der Seite
„Fernanmeldung“ der Einstellungen „Andere können sich hier anmelden“ ein. Das öffnet auch die Firewall dafür und sagt,
was am anderen Computer einzutippen ist. Siehe auch [sshd](../commands/sshd.md).
