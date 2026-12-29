<!-- Translated from English page c779f794. -->

# Kalender

Zeigt, was wann geschieht: Termine, Geburtstage, Feiertage und Einladungen, nach Monat, Woche, Tag
oder als Liste, und was zu tun ist.

- Zwei Klicks auf einen Tag oder eine Stunde tragen dort etwas ein. Ziehen Sie über mehrere Tage
  oder Stunden für etwas, das länger dauert
- Ziehen Sie einen Termin auf einen anderen Tag oder eine andere Stunde, oder ziehen Sie an seinem
  Rand, um ihn länger oder kürzer zu machen
- Zwei Klicks auf einen Termin öffnen ihn. „Wiederholung“ ist für das, was immer wieder stattfindet,
  „Erinnerung“ für eine Nachricht, bevor es beginnt, auch wenn dieses Fenster geschlossen ist
- Wenn sich etwas wiederholt, werden Sie gefragt, welche Termine Sie meinen: „Nur dieser“, „Dieser
  und alle späteren“ oder „Die ganze Serie“
- `Ctrl+Z` nimmt zurück, was Sie zuletzt getan haben, auch das Löschen

Links stehen Ihre Kalender. Ein Klick auf das Kästchen vor einem Kalender blendet ihn aus. Unter der
rechten Maustaste finden Sie seinen Namen, seine Farbe und „Als Datei speichern …“. Die Geburtstage
sind die Ihrer [Kontakte](contacts.md). Unter der rechten Maustaste gibt es dort „Erinnerungen an
Geburtstage …“, für eine Nachricht am selben Tag oder einige Tage vorher.

Die Zeiten sind die Ihrer Uhr. Wählen Sie für einen Termin in einem anderen Land dessen Zeitzone: Er
wird zu der Zeit angezeigt, die es dann hier ist, auch wenn die Uhren nur in einem der beiden Länder
umgestellt werden.

## Aufgaben

Eine Aufgabe ist etwas, das zu tun ist, mit oder ohne Tag, bis zu dem es erledigt sein muss.
„Aufgaben“, neben Monat und Woche, zeigt sie alle. Schreiben Sie in das Feld oben und drücken Sie
`Enter`, um eine neue einzutragen. Ein Klick auf das Kästchen einer Aufgabe hakt sie ab. Eine
Aufgabe, die sich wiederholt, kommt für das nächste Mal wieder.

- Zwei Klicks auf eine Aufgabe öffnen sie, für ihren Tag, ihre Priorität, eine Erinnerung und
  Notizen
- Aufgaben mit einem Tag stehen auch in der Ansicht von Monat, Woche und Tag. Ziehen Sie sie auf
  einen anderen Tag
- Mit „Auch Erledigtes“ sehen Sie auch die abgehakten

## Tasten

- `Ctrl+N`: ein neuer Termin
- `Ctrl+Shift+N`: eine neue Aufgabe
- `Space`: hakt in der Liste der Aufgaben eine Aufgabe ab
- `Up`, `Down`, `Left`, `Right`: zu einem anderen Tag oder einer anderen Stunde. Mit `Shift` werden
  mehrere ausgewählt
- `Enter`: öffnet den Termin oder trägt etwas ein, wo Sie gerade sind
- `Alt+Up`, `Alt+Down`: zum Termin davor oder danach
- `Page Up`, `Page Down`: der Monat, die Woche oder der Tag davor oder danach
- `Alt+1` bis `Alt+5`: Tag, Woche, Monat, Liste und Aufgaben
- `Ctrl+T`: heute
- `Ctrl+G`: irgendein anderer Tag
- `Ctrl+F`: suchen
- `Ctrl+P`: drucken

## Dasselbe auf Ihrem Telefon

„Konten …“ fügt den Server hinzu, auf dem Ihr Telefon seine Kalender hat, mit Ihrer E-Mail-Adresse
oder dem Namen des Servers. Von da an kommt, was Sie hier ändern, sofort dorthin, und was dort
geändert wird, ist innerhalb einer Viertelstunde hier. Ohne Verbindung können Sie weitermachen, und
Ihre Änderungen werden später gesendet. Das geht mit Servern für CalDAV, zum Beispiel Nextcloud,
Radicale und denen vieler E-Mail-Anbieter. Manche davon wollen ein Passwort, das Sie auf deren
Seiten für ein einzelnes Programm anlegen.

Google lässt Programme wie dieses nur lesen, mit der Privatadresse, die dort in den Einstellungen
des Kalenders steht. Bei Microsoft geht das ebenso mit einem Kalender, der dort veröffentlicht ist:
„Kalender abonnieren …“ nimmt eine solche Adresse an. Das ist auch für Feiertage, Spielpläne und
Stundenpläne da.

## Einladungen

„Gäste“ ist für alle, die kommen sollen. Wenn Sie speichern, werden Sie gefragt, ob die Gäste eine
E-Mail bekommen. Was sie antworten, kommt als E-Mail zurück, und [E-Mail](mail.md) trägt sie in den
Kalender ein. Dasselbe geschieht mit Einladungen, die andere Ihnen schicken. Beantworten können Sie
sie dort oder hier.

„Passende Zeit finden …“, unter den Gästen, zeigt einen Tag mit einer Zeile für jeden Gast und wann
er beschäftigt ist, und „Nächste freie Zeit“ findet die nächste Zeit, die allen passt. `Left` und
`Right` gehen eine halbe Stunde weiter oder zurück, `Up` und `Down` einen Tag. Das geht, wenn Ihr
Konto auf einem Server ist, der auch die Kalender Ihrer Gäste hat, wie in einer Firma oder einer
Familie. Der Server sagt, wann sie beschäftigt sind, aber nicht, womit. Über alle anderen ist nichts
bekannt.

## Drucken

`Ctrl+P` druckt einen Monat, Wochen, Tage mit ihren Stunden, eine Liste oder Ihre Aufgaben, von
einem Tag bis zu einem anderen. „Als PDF speichern …“ macht stattdessen eine Datei.

## Dateien

„Aus Datei übernehmen …“ liest `.ics`-Dateien, die fast jeder Kalender schreiben kann. Sie können
sie auch auf das Fenster ziehen. Im Terminal arbeitet [omg-agenda](../commands/omg-agenda.md) mit
denselben Kalendern.
