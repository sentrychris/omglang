<!-- Translated from English page 8c1bbcd8. -->

# Dokumente

Zeigt PDF-Dateien: Bücher, Formulare, Folien, alles, was überall gleich aussehen soll.

- `Page Down`, `Page Up` oder das Rad: weiter, zurück; `Ctrl+Page Down` eine ganze Seite
- `Ctrl+Home`, `Ctrl+End`: die erste Seite, die letzte
- `Ctrl+G`: zu einer Seite, nach ihrer Nummer
- `Ctrl++`, `Ctrl+-` oder das Rad mit `Ctrl`: größer, kleiner
- `Ctrl+1`: die ganze Seite; `Ctrl+2`: so breit wie das Fenster; `Ctrl+0`: wie auf Papier
- `Ctrl+R`: dreht die Seiten. Die Datei bleibt, wie sie ist
- `F9`: das Inhaltsverzeichnis und kleine Bilder aller Seiten, an der Seite
- `Ctrl+F`: findet Wörter; `F3` die nächste Stelle, `Shift+F3` die vorige
- `Ctrl+C`: kopiert die Wörter, die Sie mit der Maus markiert haben
- `Alt+Left`: dorthin zurück, wo Sie waren, bevor Sie einem Link gefolgt sind
- `F5`: eine Präsentation, eine Seite nach der anderen auf dem ganzen Bildschirm; `Escape` beendet sie
- `Ctrl+P`: druckt es, siehe [Drucken](print.md)
- `Ctrl+H`, `Ctrl+U`, `Ctrl+K`: hebt die Wörter hervor, die Sie markiert haben, unterstreicht sie, streicht sie durch
- `Ctrl+S`: speichert, was Sie ausgefüllt oder geschrieben haben; `Ctrl+Shift+S` speichert eine Kopie

Jedes Dokument öffnet sich auf der Seite, auf der Sie es verlassen haben. Wenn sich seine Datei
ändert, zeigt das Fenster die neue.

Ein gesperrtes Dokument fragt nach seinem Passwort. Das Fenster behält es nicht.

## Formulare

Wo Sie etwas ausfüllen können, ist die Seite hellblau. Klicken Sie dorthin, oder gehen Sie mit `Tab`
von Feld zu Feld. `Space` kreuzt ein Kästchen an, `Enter` beendet eine Zeile. `Ctrl+Z` nimmt zurück,
was Sie zuletzt getan haben.

Nichts steht in der Datei, bis Sie sie speichern. Das Fenster fragt, bevor es sich mit etwas
schließt, das nicht gespeichert ist. Sie können ein Formular auch drucken, ohne es zu speichern.

Zahlen und Daten sehen so aus, wie der Verfasser sie haben will. Schreiben Sie sie, wie Sie möchten: Das
Fenster sagt, was nicht stimmt, wenn es etwas nicht lesen kann. Übliche Summen werden ausgerechnet,
während Sie schreiben. Wenn ein Formular andere hat, sagt das Fenster, dass Sie sie selbst eintragen
müssen.

Ein Knopf, der ein Formular über das Internet schickt, tut hier nichts. Speichern Sie das Formular, und
schicken Sie die Datei.

Wenn jemand das Dokument unterschrieben hat, fragt das Fenster vor der ersten Änderung, weil die
Unterschrift danach vielleicht nicht mehr gilt. Manche Verfasser erlauben nicht, dass ihre Formulare
ausgefüllt werden. Das Fenster sagt es dann.

## Notizen

Markieren Sie Wörter mit der Maus, und drücken Sie `Ctrl+H`. Der Knopf mit dem Stift kann mehr: ein
Zettel mit einer Notiz, Worte, die Sie auf die Seite schreiben, und Zeichnen. Er ändert auch die Farben.
Klicken Sie auf eine Notiz, um sie auszuwählen, und drücken Sie `Enter`, um sie zu lesen, oder `Delete`,
um sie zu entfernen.

Eine Liste aller Notizen steht an der Seite. Sie bleiben im Dokument, wenn Sie es speichern, sodass auch
andere sie sehen.

## Unterschreiben

„Unterschreiben …“ im Menü „Datei“ setzt Ihre Unterschrift in das Dokument. Klicken Sie dorthin, wo sie
hingehört, oder drücken Sie `Enter`. Beim ersten Mal machen Sie Ihre Unterschrift: ein Name und ein
Passwort. Wenn eine Zertifizierungsstelle Ihnen eine als Datei gegeben hat (`.p12` oder `.pfx`), nehmen
Sie diese. Bewahren Sie eine Kopie davon auf, und das Passwort: Niemand kann sie Ihnen wiedergeben.

Wenn jemand ein Dokument unterschrieben hat, sagt eine Zeile über der Seite, wer es war und ob die
Unterschrift stimmt. Hinter „Unterschriften …“ sehen Sie, wann unterschrieben wurde, was danach geändert
wurde, und das Dokument, wie es damals war.

Jeder kann irgendeinen Namen in eine Unterschrift schreiben. Jede Unterschrift hat eine Nummer: Fragen
Sie die Person danach, zum Beispiel am Telefon, und vergleichen Sie die beiden. Sagen Sie dann, dass Sie
diese Unterschrift kennen. Ob jemand die eigene zurückgezogen hat, wird nicht geprüft.

## Ohne Gefahr zu öffnen

Ein Dokument kann von irgendjemandem kommen. Nichts darin wird je ausgeführt, und eines, das
beschädigt ist oder schaden soll, kann das Fenster nicht mitreißen. Ein Link ins Web öffnet sich erst
nach einer Frage, die seine Adresse zeigt.

## Was es noch nicht kann

Es ändert nicht, was auf den Seiten steht oder welche Seiten es gibt. Mit Schlüsseln auf Karten kann man
nicht unterschreiben.

Im Terminal schreibt [pdftotext](../commands/pdftotext.md) den Text eines Dokuments,
[pdfinfo](../commands/pdfinfo.md) sagt, was darüber bekannt ist, und
[pdftoppm](../commands/pdftoppm.md) macht Bilder seiner Seiten.
