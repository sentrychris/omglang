<!-- Translated from English page db183d46. -->

# Wenn etwas schiefgeht

Was Sie versuchen können und wo Sie nachsehen.

## Ein Programm antwortet nicht

Nach fünf Sekunden wird sein Fenster blass, und eine Nachricht fragt, ob es beendet werden soll.
Sein Knopf in der Leiste hat „Programm beenden“ im Menü der rechten Maustaste. Der
[Systemmonitor](../programs/monitor.md) kann alles beenden, was Ihnen gehört, und
[kill](../commands/kill.md) im Terminal auch. Was darin nicht gespeichert war, ist verloren; der
Texteditor bewahrt Ihren Text trotzdem auf.

## Der Schreibtisch antwortet nicht

`Ctrl+Alt+Backspace` beendet ihn und alle Programme darin und bringt Sie zur Anmeldung.

## Der Computer startet nach einem Update nicht

Starten Sie ihn noch einmal: Nach einem Versuch, der misslungen ist, kommt das System von vor dem
Update von selbst zurück. Um selbst zu wählen, halten Sie die Leertaste gedrückt, während der
Computer startet. Startet keines von beiden, [repariert ein USB-Stick die Platte](install.md).

## Die Platte ist voll

Leeren Sie den Papierkorb, und sehen Sie mit [Speicherplatz](../programs/space.md) nach, was groß
ist. Solange nichts mehr hineinpasst, können Programme nicht speichern.

## Der Arbeitsspeicher ist voll

Programme und was darin offen ist brauchen Arbeitsspeicher. Wenn nur noch wenig da ist, sagt das
eine Meldung und nennt das Programm, das am meisten hat: Schließen Sie es, oder etwas von dem, was
darin offen ist. Wenn gar nichts mehr da ist, beendet das System das Programm, das am meisten hat,
und eine Meldung sagt, welches es war. Der [Systemmonitor](../programs/monitor.md) zeigt, wie viel jedes hat.

## Kein Netzwerk

Die Seite „Netzwerk“ der Einstellungen sagt, was der Computer weiß. Im Terminal:

    cat /proc/net/status

- `card none`: Es gibt keine Netzwerkkarte oder eine, die OMG OS nicht kennt.
- `link down`: Sehen Sie nach dem Kabel.
- WLAN: [omg-wifi](../commands/omg-wifi.md) sagt, wie es steht und was zuletzt schiefging.
- `state asking`: Der Router hat noch keine Adresse vergeben. Ist er an?
- `state taken`: Ein anderer Computer hat die Adresse, die von Hand eingetippt wurde.
- Eine Seite geht mit ihrem Namen nicht auf, andere aber doch: Der Server ist weg, nicht Ihr
  Netzwerk.
- Andere erreichen ein Programm hier nicht: Es braucht eine Regel, siehe
  [Das Netzwerk](network.md).

## Ein Gerät mit Bluetooth verbindet sich nicht

Halten Sie ihre Bluetooth-Taste oder die Einschalttaste gedrückt, bis ein Licht blinkt: Erst dann
können andere sie finden. Wählen Sie dann „Geräte suchen“ auf der Seite „Bluetooth“ der
Einstellungen. Dieselbe Seite sagt auch, wenn der Adapter des Computers nicht funktioniert, und
warum. War das Gerät seither mit einem anderen Computer verbunden, wählen Sie „Vergessen …“ und
verbinden Sie es neu. Nach dem Passwort einer verschlüsselten Platte wird gefragt, bevor es
Bluetooth gibt: Dafür braucht es die Tastatur des Computers oder eine mit Kabel.
Kopfhörer, die mit einem Telefon verbunden sind, antworten anderen oft nicht: Trennen Sie sie zuerst dort.

## Kein Ton

Ist er stumm geschaltet? Die Leiste hat ein Zeichen mit einem Lautsprecher und darin einen Regler für
jedes Programm. Wenn das Zeichen fehlt, wurde keine Soundkarte gefunden, oder der Dienst ist zu
Ende: `service log sound` sagt, warum, und `admin service restart sound` startet ihn wieder.

## Die anderen hören mich nicht

Klicken Sie auf der Seite „Ton“ der Einstellungen auf „Mikrofon ausprobieren“ und sprechen Sie: Der
Balken daneben muss sich bewegen. Tut er das kaum, schieben Sie den Regler darüber nach rechts. Gibt
es mehrere Mikrofone, wählen Sie das richtige. Manche Headsets haben einen eigenen Schalter. Solange
ein Programm zuhört, ist in der Leiste am Bildschirmrand ein rotes Mikrofon, und ein Klick darauf sagt,
welches es ist.

## Falsche Buchstaben

Wählen Sie Ihre Tastatur auf der Seite „Tastatur“ der Einstellungen. Auf Tastaturen mit zwei
Alphabeten sagt das Zeichen in der Leiste, welches an ist.

## Ein Befehl sagt „Permission denied“

Die Datei gehört jemand anderem. `ls -l` sagt, wem. Für die Dateien des Systems gibt es
[admin](../commands/admin.md).

## Jemand soll es sich ansehen

Das sagt jemandem am meisten, der das System kennt:

    uname -a
    dmesg > kernel.txt
    service > services.txt

Man kann es als Dateien verschicken. Lesen Sie sie vorher: Die Namen Ihrer Dateien und Programme
können darin stehen.
