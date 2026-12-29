<!-- Translated from English page 037999ab. -->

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
Dateien sind in `/media`. Bevor Sie ihn herausziehen, klicken Sie dort mit der rechten Taste
auf seinen Namen und wählen „Auswerfen“: Eine Nachricht sagt, wann alles geschrieben ist.

Sticks und Speicherkarten haben FAT32 oder exFAT, die gelesen und geschrieben werden. Dateien
von Windows (NTFS) und Linux (ext4, btrfs, XFS) lassen sich nur lesen. Die von Windows lassen sich
ändern, nachdem Sie im selben Menü wie „Auswerfen“ „Änderungen erlauben...“ gewählt haben. Wenn
ein Stick verschlüsselt ist, fragt der Desktop nach seinem Passwort.

[USB-Sticks](../programs/sticks.md) löscht einen Stick und verschlüsselt ihn.

## Kameras und Telefone

Schließen Sie das Gerät mit einem USB-Kabel an und wählen Sie "Dateien darauf zeigen" in der
Nachricht, die dann kommt, oder seinen Namen links in Dateien. Ein Telefon muss entsperrt sein,
und es fragt, wofür das Kabel da ist: Wählen Sie das Übertragen von Dateien, wie auch immer
Ihr Telefon das nennt. Kopieren Sie Ihre Bilder von dort in Ihren eigenen Ordner, wie andere
Dateien auch.

Die Bilder der meisten Kameras und Telefone sind im Ordner `DCIM`. Telefone nehmen auch
Dateien an, die meisten Kameras nicht. Wenn Sie etwas auf ein Telefon kopiert haben, wählen
Sie "Auswerfen" im Menü seines Namens, bevor Sie es abziehen.

Einen Papierkorb gibt es auf diesen Geräten nicht: Das Programm fragt, bevor es dort etwas
endgültig löscht.

## Sicherungen

Ein Datenträger kann kaputtgehen und ein Computer gestohlen werden.
[Sicherungen](../programs/backup.md) bewahrt ältere Versionen Ihrer Dateien auf einem Stick
auf, auch von selbst, immer wenn der Stick eingesteckt wird, und holt einzelne Dateien zurück.

## Versteckte Dateien

Namen, die mit einem Punkt beginnen, werden weggelassen. Programme bewahren ihre
Einstellungen darin auf, die meisten in `~/.config`. `Ctrl+H` zeigt sie.

## Im Terminal

[ls](../commands/ls.md) zeigt, was in einem Ordner ist, [cp](../commands/cp.md) kopiert,
[mv](../commands/mv.md) verschiebt und benennt um, [find](../commands/find.md) sucht Dateien
und [grep](../commands/grep.md) Wörter darin. [rm](../commands/rm.md) löscht sofort: Es kennt
den Papierkorb nicht.
