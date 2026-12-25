<!-- Translated from English page 744ff60f. -->

# Einstellungen

Farben, Größe, Tastatur, Uhr, Ton, Netzwerk und Benutzer sind in einem Fenster, das im Starter
Einstellungen heißt.

Was Sie ändern, gilt sofort und nur für Sie. Das Netzwerk und die Liste der Benutzer gehören
zum Computer, deshalb fragt das Programm dort nach Ihrem Passwort.

- **Alles ist zu klein**: Die Seite „Aussehen“ macht es größer, bis zum Dreifachen.
- **Schwer zu sehen, zu hören oder zu drücken**: die Seite „Barrierefreiheit“. Siehe
  [Sehen, Hören und Hände](access.md).
- **Die falsche Sprache**: die Seite „Sprache“. Der Schreibtisch wechselt sofort, ein
  Programm beim nächsten Start.
- **Hell oder dunkel** und eine Farbe oder ein Bild für den Hintergrund: auch „Aussehen“.
- **Die falschen Buchstaben** erscheinen: Die Seite „Tastatur“ hat eine Liste von 116
  Tastaturen. Siehe [Sprachen und Tastaturen](languages.md).
- **Die Uhr geht um Stunden falsch**: Wählen Sie Ihren Ort auf der Seite „Datum und Uhrzeit“.
  Wenn die Zeit selbst falsch ist, stellt sie `admin date -s "2026-12-25 18:30"` im
  Terminal.
- **Kein Netzwerk**: siehe [Wenn etwas schiefgeht](trouble.md).
- **Der Bildschirm wird gesperrt**, nach zehn Minuten ohne eine Taste, bei Benutzern, die ein
  Passwort haben. In „Aussehen“ kann man das noch nicht ändern: Schreiben Sie `lock = 30` in
  die Datei unten für eine halbe Stunde, oder `0` für nie.

Das alles steht in der Datei `~/.config/omg/desktop.toml`, die Sie auch mit einem Editor ändern
können. Eine Sekunde später hat der Schreibtisch es gesehen.
