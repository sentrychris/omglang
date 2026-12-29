<!-- Translated from English page 8109f095. -->

# E-Mail

Liest und schreibt E-Mails mit dem Konto, das Sie bei einem Anbieter oder auf einem eigenen
Server haben.

## Ihr Konto

Beim ersten Mal fragt das Programm nach Ihrem Namen, Ihrer Adresse und Ihrem Passwort und sucht
die Server, die zu der Adresse gehören. Es zeigt deren Namen, bevor es das Passwort dorthin
schickt. Findet es sie nicht, steht auf den Hilfeseiten Ihres Anbieters, wie sie heißen: Suchen
Sie nach „IMAP“ und „SMTP“.

- Viele Anbieter wollen ein Passwort, das nur für ein Mailprogramm gemacht ist, ein
  „App-Passwort“. Sie machen es auf der Seite des Anbieters, wo Sie auch Ihr Passwort ändern.
  Google, Apple, Yahoo und Fastmail halten es so
- Outlook.com und Hotmail lassen niemanden mehr mit einem Passwort herein, und Proton Mail nur
  mit einem eigenen Programm. Sie gehen hier nicht
- „Das Passwort behalten“: Es wird verschlüsselt aufbewahrt und öffnet sich, wenn Sie sich mit
  Ihrem Passwort anmelden. Sonst werden Sie jedes Mal gefragt

Unter „Datei“ stehen die Einstellungen jedes Kontos und „Weiteres Konto …“.

Kommen in demselben Konto auch E-Mails an andere Adressen an, tragen Sie diese in den
Einstellungen bei „Ihre anderen Adressen“ ein. Dann stehen sie beim Schreiben unter „Von“ zur
Wahl, und eine Antwort geht von der Adresse aus, an die die E-Mail geschrieben war. Ihr Anbieter
muss das erlauben.

## Lesen

Links stehen die Ordner mit der Zahl der E-Mails, die Sie noch nicht gelesen haben. Die E-Mail,
die Sie wählen, steht unter der Liste und gilt nach einer Sekunde als gelesen.

- `Up`, `Down`: eine andere E-Mail; `Enter` öffnet sie in einem eigenen Fenster
- `Ctrl+J`: die nächste ungelesene
- `Ctrl+M`: markiert sie als ungelesen oder als gelesen
- `Ctrl+D`: gibt ihr einen Stern oder nimmt ihn weg
- `Ctrl+E`: ins Archiv, wenn Ihr Anbieter eines hat
- `Delete`: in den Papierkorb. Was dort gelöscht wird, ist endgültig weg
- `Shift` oder `Ctrl` und ein Klick wählt mehrere aus. Sie lassen sich in einen Ordner ziehen
- `F5`: sieht nach neuen E-Mails. Sie kommen auch von selbst

„Suchen“ findet Namen, Adressen und Betreffe, während Sie tippen. `Enter` durchsucht auch die
Texte der E-Mails, erst auf diesem Computer und dann auf dem Server. Alle Wörter müssen in der
E-Mail stehen. Wörter, die zusammengehören, stehen in Anführungszeichen: `"cup of tea"`.

E-Mails, die Sie geöffnet haben, und die der letzten 30 Tage liegen auf diesem Computer und
lassen sich ohne Netz lesen. Was Sie inzwischen mit ihnen tun, geschieht später auch auf dem
Server.

## Neue E-Mails einsortieren

„Regeln für neue E-Mails …“ im Menü „Datei“ legt neue E-Mails in Ordner, markiert sie als gelesen
oder gibt ihnen einen Stern. Eine Regel nennt Wörter aus Absender, Empfänger oder Betreff, und die
erste passende gilt. „E-Mails wie diese einsortieren …“ im Menü „E-Mail“ beginnt eine Regel mit
dem Absender der angezeigten E-Mail.

Regeln wirken, solange das Mailprogramm läuft. Eine E-Mail, die Sie in den Posteingang
zurückholen, bleibt dort.

## Einladungen

Eine E-Mail mit einer Einladung zeigt, worum es geht, wann und wo, und fragt „Ja“, „Vielleicht“
oder „Nein“. Ihre Antwort geht an den, der Sie einlädt, und bei Ja oder Vielleicht steht der
Termin in Ihrem Kalender. Sie können die Antwort später in derselben E-Mail ändern. Solange Sie
auf keinen Knopf drücken, wird nichts eingetragen, und niemand erfährt, dass Sie sie gelesen
haben.

Wenn etwas abgesagt wird oder jemand auf Ihre Einladung antwortet, bringt ein Knopf Ihren Kalender
auf den neuen Stand. Kommt die E-Mail von jemand anderem als die Einladung, steht das über den
Knöpfen.

## Schreiben

`Ctrl+N` beginnt eine E-Mail, `Ctrl+R` antwortet auf die gezeigte, `Ctrl+Shift+R` antwortet allen,
die sie bekommen haben, und `Ctrl+L` leitet sie weiter. Während Sie einen Namen tippen, werden
Ihnen Leute aus Ihren Kontakten angeboten und solche, von denen Sie E-Mails bekommen oder denen
Sie geschrieben haben: `Down` und `Enter` nehmen einen davon. „Absender zu den Kontakten
hinzufügen“ im Menü „E-Mail“ merkt sich jemanden.

- `Ctrl+Enter`: schickt sie ab. Ohne Netz wartet sie und geht ab, sobald es eines gibt
- `Ctrl+S`: legt sie zu Ihren Entwürfen. Öffnen Sie sie dort, um weiterzuschreiben
- „Datei anhängen …“: Sie können Dateien auch in das Fenster ziehen
- „Kopien …“: andere, die sie auch bekommen. Die Namen unter „Blindkopie an“ sieht niemand

Was Sie schreiben, wird gesichert, während Sie schreiben. Geht der Computer aus, ist das Fenster
wieder da, wenn Sie das Programm das nächste Mal öffnen.

Eine E-Mail, die der Server ablehnt, bleibt unter „Wartet auf den Versand“, mit dem Grund. Öffnen
Sie sie, um sie zu ändern, und schicken Sie sie noch einmal ab.

## Unterschriebene und verschlüsselte E-Mails

Eine unterschriebene E-Mail zeigt, von wem sie ist und dass niemand sie geändert hat. Eine
verschlüsselte können nur die Empfänger lesen; jede andere kann jeder lesen, der unterwegs einen
Server betreibt. Für beides brauchen Sie einen Schlüssel: „Ihre Schlüssel …“ im Menü „Datei“,
unter Ihrer Adresse, erstellt einen oder holt einen aus einer Datei. Das kann ein Zertifikat Ihrer
Firma sein (S/MIME) oder ein Schlüssel aus einem anderen Programm (OpenPGP).

- „Unterschreiben“, wenn Sie eine E-Mail schreiben: Ihr Schlüssel geht mit, damit andere
  verschlüsselt antworten können
- „Verschlüsseln“: Dafür braucht es einen Schlüssel von allen Empfängern. Er kommt mit einer
  E-Mail, die sie unterschrieben haben, oder aus einer Datei, mit „Schlüssel von anderen …“ im
  Menü „Datei“
- Über einer unterschriebenen E-Mail steht, wer sie unterschrieben hat oder was nicht stimmt.
  „Einzelheiten …“ sagt mehr
- Jeder kann einen Schlüssel mit jedem Namen erstellen. Um sicher zu sein, fragen Sie den Besitzer
  nach der Nummer, zum Beispiel am Telefon, und vergleichen Sie sie: „Die Nummer vergleichen …“
- „Eine Kopie speichern …“, bei Ihren Schlüsseln: Ohne Ihren Schlüssel kann niemand die für Sie
  verschlüsselten E-Mails lesen, auch Sie nicht

Wer wem schreibt und wann, können andere trotzdem sehen. „Suchen“ findet nicht, was in
verschlüsselten E-Mails steht.

## Was nicht gezeigt wird

- Bilder, die nicht in der E-Mail selbst sind, werden nie geholt: Der Absender sähe sonst, wann
  und wo Sie sie lesen
- Nichts in einer E-Mail wird ausgeführt, und was wie eine Webseite gestaltet ist, zeichnet ein
  Prozess, der sonst nichts darf
- Ein Link sagt, wohin er führt, und fragt, bevor er den Browser öffnet. Der Name im Text kann ein
  anderer sein als der der Seite: Lesen Sie den in der Frage
- Eine Datei, die ein Programm sein könnte, wird von hier aus nicht geöffnet. Sie können sie
  speichern, wenn Sie wissen, wer sie warum geschickt hat
- Eine verschlüsselte E-Mail, die unterwegs geändert wurde, wird nicht gezeigt, und auch keine für
  einen Schlüssel, den Sie nicht haben. Stattdessen steht das da

## Ist es sicher?

Was zu Ihren Servern geht, ist verschlüsselt, und ein Server muss zeigen, wer er ist. Kann er das
nicht, werden Sie gefragt. Machen Sie nur weiter, wenn Sie den Server selbst betreiben oder wenn
der, der ihn betreibt, Ihnen dieselben Zahlen genannt hat.

Aber dieses Programm und seine Verschlüsselung sind als Teil von OMG entstanden, und niemand
außerhalb des Projekts hat sie geprüft. Nehmen Sie es nicht für das, was um jeden Preis geheim
bleiben muss.

Im Terminal gibt es den Befehl [mail](../commands/mail.md).
