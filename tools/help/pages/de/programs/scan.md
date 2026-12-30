<!-- Translated from English page 72336665. -->

# Scannen

Scannt Seiten mit einem Scanner in Ihrem Netzwerk oder an USB und speichert sie als PDF oder als
Bilder.

1. Legen Sie eine Seite auf das Glas oder einen Stapel in den Einzug
2. Drücken Sie „Scannen“ oder die Taste `Enter`
3. Tun Sie das für weitere Seiten noch einmal
4. Drücken Sie „Speichern …“ oder die Tasten `Ctrl+S`

- „Scanner“: Ein Scanner, der gefunden wird, kommt von selbst in die Liste
- „Woher“: vom Glas oder aus dem Einzug. Sobald Papier im Einzug liegt, ist er gewählt, wenn Sie
  nichts anderes gewählt haben
- „Auflösung“: wie fein es wird. 300 dpi sind gut für Briefe, 600 für Fotos. Mehr macht die Dateien
  viel größer
- „Papier“: wie groß die Seite ist. „Ganz“ ist alles, was der Scanner erreicht

## Die Seiten

Die Knöpfe unter einer Seite drehen sie, bringen sie an eine andere Stelle oder entfernen sie.

- `Page Up`, `Page Down`: die Seiten, wenn die Tastatur bei der Seite ist
- `Ctrl+L`, `Ctrl+R`: dreht die Seite nach links oder nach rechts
- `Delete`: entfernt die Seite

In einem PDF sind alle Seiten in einer Datei. Als JPEG oder PNG wird aus jeder Seite ein Bild, und
mehrere bekommen Nummern. Das wählen Sie dort, wo Sie den Namen schreiben.

`Escape` hält den Scanner an. Wenn er nicht scannt, schließt es das Fenster und fragt vorher, falls
es Seiten gibt, die Sie nicht gespeichert haben.

## Die Wörter

„Die Wörter können gesucht werden“ ist angekreuzt. Die Wörter auf jeder Seite werden gelesen,
wenn sie gescannt ist, und in der PDF-Datei gespeichert, wo sie niemand sieht. So finden Sie den
Brief später nach dem, was darin steht, können daraus kopieren und ihn sich vorlesen lassen.
Eine Seite, die verkehrt herum im Scanner lag, wird gedreht.

Das geschieht auf Ihrem Computer. Nichts wird irgendwohin geschickt. Handschrift wird nicht
gelesen, und in Bildern als JPEG oder PNG ist kein Platz für Wörter.

## Kopien

„Drucken …“ oder `Ctrl+P` gibt die Seiten an das Fenster, das [druckt](print.md). Dort wählen Sie den
Drucker und wie viele Kopien es werden. Seiten, die auf beiden Seiten gescannt wurden, werden auch
auf beiden Seiten gedruckt, wenn der Drucker das kann. Die Seiten müssen dafür nicht gespeichert sein.

## Ein Scanner, der ein Passwort verlangt

Dann fragt ein Dialog danach. Viele Scanner wollen nur ein Passwort und keinen Namen. Das Fenster
vergisst es, wenn Sie es schließen, und es wird nirgends aufgeschrieben. Wenn der Dialog sagt, dass
andere das Passwort lesen könnten, verschlüsselt der Scanner nicht, was man ihm schickt. Nehmen Sie
dann eines, das sonst nichts öffnet.

Wenn das Fenster fragt, ob ein Scanner noch derselbe ist, zeigt er ein anderes Zertifikat als bisher.
Das ist richtig, wenn er neu eingerichtet wurde. Hat das niemand getan, fragen Sie, wer sich um das
Netzwerk kümmert.

## Wenn kein Scanner gefunden wird

Es geht mit Scannern, auf deren Karton „AirPrint“ oder „Mopria“ steht, wie bei vielen Druckern mit
Scanner. Solche, die einen eigenen Treiber brauchen, gehen nicht.

- Ist er eingeschaltet und im selben Netzwerk wie dieser Computer?
- „Einen Scanner hinzufügen …“ nimmt seine Adresse. Der Scanner zeigt sie in seinem Menü, meistens
  unter „Netzwerk“
- Am USB-Kabel kann es ein paar Sekunden dauern, bis er da ist

Im Terminal gibt es die Befehle [scan](../commands/scan.md) und
[scanners](../commands/scanners.md). [ocr](../commands/ocr.md) liest Bilder, die Sie schon
haben.
