<!-- Translated from English page 6cd4b5ca. -->

# USB-Sticks

Öffnet, wirft aus, löscht und verschlüsselt die USB-Sticks, die eingesteckt sind.

Wählen Sie einen in der Liste und drücken Sie einen der Knöpfe darunter:

- **Dateien zeigen**: öffnet den Stick in [Dateien](files.md)
- **Auswerfen**: schreibt alles und sagt, wann der Stick herausgezogen werden kann oder dass
  ein Programm ihn noch benutzt
- **Öffnen …**: für einen verschlüsselten Stick, nach seinem Passwort. Hat Windows ihn
  verschlüsselt (BitLocker), öffnet ihn auch sein Wiederherstellungsschlüssel, und seine
  Dateien lassen sich nur lesen
- **Passwort …**: gibt einem verschlüsselten Stick ein anderes Passwort
- **Löschen …**: macht den Stick neu. **Alles, was darauf ist, geht verloren.** Gefragt wird
  nach einem Namen und nach dem Format

Das Format ist FAT32 oder exFAT. FAT32 kann jedes Gerät lesen, aber eine Datei kann darin
höchstens 4 GB haben. exFAT nimmt Dateien jeder Größe, und alte Geräte kennen es nicht.

Mit „Mit einem Passwort verschlüsseln“ kann niemand den Stick lesen, der das Passwort nicht
kennt. OMG OS und Linux können ihn öffnen, Windows nicht. **Wenn Sie das Passwort vergessen,
sind die Dateien verloren.**

Löschen entfernt nicht die alten Dateien, sondern nur, was sagt, wo sie sind. Mit dem richtigen
Werkzeug kann jemand sie finden, wenn der Stick vorher nicht verschlüsselt war.

Im Terminal macht [omg-sticks](../commands/omg-sticks.md) dasselbe.
