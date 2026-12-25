<!-- Translated from English page ca6f91c3. -->

# Dateien und Ordner

Was Sie machen, liegt in Ihrem persönlichen Ordner, und das Programm Dateien zeigt ihn.

Jeder hat einen: `/home/ada` gehört Ada, und niemand sonst kann hineinsehen. Im Terminal
steht `~` dafür. Neue Texte, Bilder des Bildschirms und was Sie entpacken, sind auch dort.

- **Etwas finden**: `Ctrl+F` in [Dateien](../programs/files.md) sucht nach Namen in dem
  Ordner, der offen ist, und in allen darunter. „Auch in den Dateien suchen“ im Menü
  Ansicht sucht Texte nach dem, was darin steht.
- **Etwas zurückholen**: Was Sie wegwerfen, liegt im Papierkorb, links in Dateien, bis Sie
  ihn leeren. Ziehen Sie es heraus, oder wählen Sie mit der rechten Maustaste
  „Wiederherstellen“. `Ctrl+Z` nimmt zurück, was Sie zuletzt getan haben.
- **Ein anderes Programm** für eine Art von Datei: rechte Maustaste, „Öffnen mit“,
  „Anderes Programm“ und „Immer für diese Art von Datei verwenden“.
- **Ein Archiv entpacken** (`.zip`, `.tar.gz` und andere): zwei Klicks darauf, oder
  „Hier entpacken“. „Komprimieren“ macht eines.
- **Platz schaffen**: [Speicherplatz](../programs/space.md) zeigt, was am meisten davon
  braucht. Was im Papierkorb ist, braucht Platz, bis er geleert wird.

## USB-Sticks

Ein USB-Stick ist einen Augenblick nach dem Einstecken da: Dateien zeigt ihn links, und seine
Dateien sind in `/media`. Bevor Sie ihn herausziehen, warten Sie, bis alles kopiert ist, und
noch ein paar Sekunden: Dann ist alles auf dem Stick.

Sticks und Speicherkarten bis 32 GB haben meistens FAT32. Das wird gelesen und geschrieben.

## Versteckte Dateien

Namen, die mit einem Punkt beginnen, werden weggelassen. Programme bewahren ihre
Einstellungen darin auf, die meisten in `~/.config`. `Ctrl+H` zeigt sie.

## Im Terminal

[ls](../commands/ls.md) zeigt, was in einem Ordner ist, [cp](../commands/cp.md) kopiert,
[mv](../commands/mv.md) verschiebt und benennt um, [find](../commands/find.md) sucht Dateien
und [grep](../commands/grep.md) Wörter darin. [rm](../commands/rm.md) löscht sofort: Es kennt
den Papierkorb nicht.
