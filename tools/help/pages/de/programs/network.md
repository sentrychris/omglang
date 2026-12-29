<!-- Translated from English page 4c6983a3. -->

# Netzwerkordner

Öffnet Ordner anderer Computer: von Windows, von einem NAS und von Computern mit SSH.

Es listet die Computer in Ihrem Netzwerk auf, die Ordner für andere haben. Zwei Klicks auf einen
zeigen seine Ordner, und zwei Klicks auf einen Ordner öffnen ihn. Dann zeigt ihn der
[Dateimanager](files.md), und jedes Programm kann dort Dateien öffnen und speichern. Im Dateimanager
steht er links, und „Netzwerkordner …“ in dessen Menü „Gehe zu“ öffnet dieses Fenster.

- Ein Computer, der nicht in der Liste steht, lässt sich mit seiner Adresse öffnen, wie
  `smb://nas/photos` oder `sftp://ada@nas/srv/music`
- Beim ersten Mal zeigt ein Computer mit SSH seinen Schlüssel. Vergleichen Sie ihn mit dem, den der
  Computer selbst zeigt. Sie werden nur einmal gefragt
- „Als Gast“: ohne Namen, wenn der andere Computer das erlaubt
- „Aus der Liste nehmen“: vergisst eine Adresse, die Sie früher geöffnet haben

Ihr Passwort wird nirgends gespeichert: Sobald dieses Fenster geschlossen ist, wird beim nächsten
Ordner wieder danach gefragt. Wenn Sie sich abmelden, werden alle Ordner geschlossen.

## Wenn etwas nicht geht

- **Niemand wird gefunden**: Viele Computer sagen nicht, dass sie da sind. Versuchen Sie die Adresse
- **Der Name oder das Passwort stimmt nicht**: Es zählt Ihr Name auf dem anderen Computer. Bei Windows
  ist das oft die Mailadresse Ihres Kontos dort
- **Es kennt nur das alte SMB 1**: Dieser Weg ist nicht sicher und wird hier nicht angeboten. Oft lässt
  sich in den Einstellungen des anderen Computers ein neuerer wählen
- **Es antwortet nicht mehr**: Programme bekommen nach ein paar Sekunden einen Fehler. Der Ordner geht
  wieder, wenn der Computer zurück ist

Von hier aus können noch keine Ordner freigegeben werden. Mit SSH erreichen andere Computer Ihre: siehe
[sshd](../commands/sshd.md). Im Terminal gibt es [omg-folder](../commands/omg-folder.md).
