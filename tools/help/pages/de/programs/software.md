<!-- Translated from English page 00211888. -->

# Software

Findet Programme, installiert sie, bringt neue Versionen und entfernt sie wieder.

Programme kommen aus Quellen. Eine Quelle wird von jemandem betrieben: einem Freund, einer
Schule, einem Projekt. OMG OS bringt keine mit, also fügen Sie als Erstes eine hinzu, mit
dem Knopf „Quelle hinzufügen …“. Er fragt nach einem Namen Ihrer Wahl und der Adresse, die
man Ihnen gegeben hat.

Ein installiertes Programm kann alles tun, was Sie tun können, auch Ihre Dateien lesen und
löschen. Ist es für alle installiert, gilt das für die Dateien von jedem. Fügen Sie nur
Quellen von Menschen hinzu, denen Sie vertrauen. Wenn eine Quelle hinzugefügt wird, sehen
Sie ihren Schlüssel: Vergleichen Sie ihn mit dem, den Ihnen ihr Besitzer auf einem anderen
Weg genannt hat.

- Klicken Sie auf ein Programm, um etwas darüber zu lesen, und dann auf „Installieren“
- „Installiert“ links zeigt, was Sie haben. Eine Zahl daneben sagt, für wie viele es eine
  neuere Version gibt, und „Alle aktualisieren“ holt sie
- „Entfernen …“ nimmt ein Programm weg. Was Sie damit gemacht haben, bleibt
- „Für alle installieren …“ gibt es für die, die das System ändern dürfen, und fragt nach
  dem Passwort. Dann haben alle das Programm, die den Computer benutzen
- `Ctrl+F` geht zum Suchfeld
- `F5` sucht nach neuen Programmen und Versionen

Ein Programm wird auf Ihrem Computer aus seinem Quelltext gebaut, was eine Minute dauern
kann. Sie können das Fenster schließen oder es anhalten: Dann hat sich nichts geändert.

Was Sie mit „Installieren“ installieren, ist nur für Sie, im Ordner `.local` Ihres
persönlichen Ordners. Was für alle installiert ist, liegt in `/opt`, und nur wer das System
ändern darf, kann es aktualisieren oder entfernen. Beides steht sofort im Starter. In einem
Terminal tut der Befehl [omg-pkg](../commands/omg-pkg.md) dasselbe.
