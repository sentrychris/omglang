<!-- Translated from English page a955b7d9. -->

# Installieren

Wie OMG OS von einem Stick oder einem Abbild auf einen Datenträger des Computers kommt.

OMG OS kann einen ganzen Datenträger nehmen, dann geht **alles darauf verloren**. Oder es
benutzt den freien Platz auf einem Datenträger mit Windows oder Linux und lässt den Rest, wie
er ist. Beides wurde nur in virtuellen Maschinen ausprobiert und nie auf einem echten Computer:
Nehmen Sie einen, dessen Daten verloren gehen dürfen, oder [machen Sie vorher eine
Kopie](files.md) aller Dateien.

1. Starten Sie den Computer von dem Stick oder dem Abbild.
2. Öffnen Sie „OMG OS installieren“ im Starter, oder tippen Sie `admin omg-install` ins
   Terminal.
3. Wählen Sie den Datenträger. Bei denen, die nicht infrage kommen, steht der Grund. Wenn genug
   Platz frei ist, wählen Sie, ob alles darauf erhalten bleiben soll.
4. Geben Sie dem Computer einen Namen, und sagen Sie, wo er steht.
5. Sagen Sie, ob Ihre Dateien verschlüsselt werden sollen. Dann kann niemand sie lesen, der den
   Datenträger mitnimmt, und der Computer fragt bei jedem Start nach einem Passwort. **Wenn Sie
   es vergessen, sind die Dateien verloren.** Das lässt sich später nicht ändern.
6. Die letzte Frage zeigt noch einmal, welcher Datenträger es ist, was verloren geht und was
   bleibt, und welche Wörter Sie eintippen müssen. Vorher wird nichts geschrieben.

Danach schreibt es, liest alles wieder und vergleicht. Ziehen Sie den Stick heraus und starten
Sie neu. Das neue System fragt, wer es benutzt.

Der Datenträger braucht zweimal Platz für das System, weil ein
[Update](../commands/omg-update.md) neben das kommt, das läuft, und etwa 150 MB mehr. Computer
mit BIOS und mit UEFI können es starten, aber nicht, solange Secure Boot an ist: Das wird im
Setup des Computers ausgeschaltet.

## Neben Windows oder Linux

Der Computer muss mit UEFI starten, und auf dem Datenträger muss 1 GB oder mehr sein, das zu
keiner Partition gehört. Vorher:

- **Kopieren Sie Ihre Dateien** woandershin. Ein Fehler in der Tabelle eines Datenträgers macht
  alles darauf unlesbar
- **Schaffen Sie Platz**: In Windows kann die Datenträgerverwaltung eine Partition verkleinern.
  Lassen Sie, was dabei frei wird, wie es ist
- **Halten Sie den Wiederherstellungsschlüssel bereit**, wenn Windows seinen Datenträger
  verschlüsselt (BitLocker). Es fragt danach vielleicht
- **Schalten Sie Windows ganz aus**: Halten Sie dabei die Umschalttaste gedrückt. Sonst schläft
  es nur, und seine Dateien sind noch offen

Wenn der Computer startet, zeigt OMG OS fünf Sekunden lang die anderen Systeme, und eine Zahl
startet eines. Auch der Desktop kann mit ihnen neu starten, dort, wo man ihn ausschaltet.
[omg-start](../commands/omg-start.md) ändert die Reihenfolge.

## Ein installiertes System startet nicht mehr

Starten Sie von dem Stick, öffnen Sie „OMG OS installieren“, wählen Sie den Datenträger und
„Das System darauf reparieren“. Das bringt das System vom Stick neben das auf dem Datenträger.
Alles in `/home` und `/etc` bleibt. Auf dieselbe Weise kommt eine neuere Version von einem
Stick auf den Datenträger.

Sagt das Fenster stattdessen, dass seine Dateien beschädigt sind, dann kann es nicht repariert
werden, und „Weiter“ löscht den Datenträger. Startet es noch? Dann machen Sie dort zuerst eine
[Sicherung](../programs/backup.md) auf einem anderen Stick: Sie sagt, welche Dateien nicht
gesichert werden konnten. Danach installieren Sie OMG OS neu und holen Ihre Dateien aus der
Sicherung zurück.

In [omg-install](../commands/omg-install.md) steht, was im Terminal möglich ist.
