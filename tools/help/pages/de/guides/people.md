<!-- Translated from English page 87373059. -->

# Benutzer und Passwörter

Mehrere Menschen können den Computer benutzen, jeder mit eigenen Dateien, Einstellungen und
Programmen.

Den ersten legen Sie an, wenn das System zum ersten Mal startet. Er darf das System ändern.
Weitere kommen auf der Seite „Benutzer“ der [Einstellungen](../programs/settings.md) dazu,
wo Sie auch sagen, wer das sonst noch darf.

- Niemand kann die Dateien der anderen lesen, außer sie erlauben es: siehe
  [chmod](../commands/chmod.md).
- Ihr Passwort ändern Sie auf derselben Seite oder mit [passwd](../commands/passwd.md).
- Ein Computer mit nur einem Benutzer, der kein Passwort hat, startet ohne Frage.
- Die Logo-Taste und `L` sperren den Bildschirm. Nach zehn Minuten sperrt er sich von
  selbst, wenn Sie ein Passwort haben.

## Für das ganze System

Das System installieren, Dienste und die Dateien anderer: Dafür braucht es mehr Rechte, als
Sie bei der täglichen Arbeit haben. Programme fragen dann nach **Ihrem** Passwort, und es
gilt nur für dieses eine Mal. Im Terminal tut das der Befehl [admin](../commands/admin.md):

    admin service restart sound

Tippen Sie Ihr Passwort nur ein, wenn Sie gerade etwas verlangt haben, das es braucht.

## Ein vergessenes Passwort

Wer das System ändern darf, kann Ihnen auf der Seite „Benutzer“ ein neues geben. Gibt es
niemand anderen, so sind die Dateien auf der Festplatte nur von einem anderen System aus zu
erreichen: Vom Anmeldebildschirm führt kein Weg am Passwort vorbei.
