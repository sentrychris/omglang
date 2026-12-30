<!-- Translated from English page 4783ea64. -->

# Einstellungen

Farben, Größe, Tastatur, Uhr, Ton, Netzwerk und Benutzer sind in einem Fenster, das im Starter
Einstellungen heißt.

Was Sie ändern, gilt sofort und nur für Sie. Das Netzwerk, die Zeit, die Firewall und die Liste der Benutzer
gehören zum Computer, deshalb fragt das Programm dort nach Ihrem Passwort.

- **Alles ist zu klein**: Die Seite „Aussehen“ macht es größer, bis zum Dreifachen.
- **Schwer zu sehen, zu hören oder zu drücken**: die Seite „Barrierefreiheit“. Siehe
  [Sehen, Hören und Hände](access.md).
- **Die falsche Sprache**: die Seite „Sprache“. Der Schreibtisch wechselt sofort, ein
  Programm beim nächsten Start.
- **Hell oder dunkel** und eine Farbe oder ein Bild für den Hintergrund: auch „Aussehen“.
- **Die falschen Buchstaben** erscheinen: Die Seite „Tastatur“ hat eine Liste von 118
  Tastaturen. Siehe [Sprachen und Tastaturen](languages.md).
- **Die Uhr geht um Stunden falsch**: Wählen Sie Ihren Ort auf der Seite „Datum und Uhrzeit“.
  Wenn die Zeit selbst falsch ist, stellt sie „Datum und Uhrzeit stellen …“ auf derselben Seite. Mit einem
  Netzwerk ist das nicht nötig: Dort sagen Server, wie spät es ist.
- **Ein anderer Name für den Computer**: die Seite „Dieser Computer“. Andere im Netzwerk finden ihn unter
  diesem Namen.
- **Von einem anderen Computer aus hier arbeiten**: die Seite „Fernanmeldung“.
- **Ein Programm hier soll für andere erreichbar sein**: die Seite „Firewall“. Siehe
  [Das Netzwerk](network.md).
- **Tastatur, Maus oder Kopfhörer ohne Kabel**: Die Seite „Bluetooth“ findet und verbindet sie.
- **Kein Netzwerk**: siehe [Wenn etwas schiefgeht](trouble.md).
- **Der Bildschirm wird gesperrt**, nach zehn Minuten ohne eine Taste, bei Benutzern, die ein
  Passwort haben. In „Aussehen“ kann man das noch nicht ändern: Schreiben Sie `lock = 30` in
  die Datei unten für eine halbe Stunde, oder `0` für nie.

Das alles steht in der Datei `~/.config/omg/desktop.toml`, die Sie auch mit einem Editor ändern
können. Eine Sekunde später hat der Schreibtisch es gesehen.
