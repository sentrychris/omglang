<!-- Translated from English page 413bdeec. -->

# Ce qui se trouve où

Les dossiers du système, les services qui tournent, et où lire ce qui s’est passé.

- `/home`: un dossier pour chaque personne
- `/bin`: les programmes du système
- `/usr/share`: ce dont ils ont besoin : polices, images, cette aide
- `/opt`: les programmes que quelqu’un a installés
- `/etc`: les paramètres de l’ordinateur : son nom, ses utilisateurs, son réseau
- `/var/log`: ce que les services ont noté
- `/media`: clés USB et cartes mémoire
- `/tmp`: pour un moment ; il est vide après chaque démarrage
- `/proc`, `/dev`: pas sur le disque : ce que le système dit de lui-même, et les périphériques

Une [mise à jour](../commands/omg-update.md) remplace `/bin` et `/usr`. `/home`, `/etc`, `/opt` et `/var` restent.

## Services

Un service est un programme qui travaille sans fenêtre, comme celui du son.
[service](../commands/service.md) en donne la liste :

    service
    service log sound
    admin service restart sound

Chacun est un petit fichier comme `/usr/lib/services/sound.toml`. Les vôtres sont dans
`/etc/services` :

    run = ["/home/ada/clock"]
    user = "ada"

Celui de `/etc` compte avant celui de `/usr`, ligne par ligne.

## Ce qui se passe

- [Journaux](../programs/logs.md) montre ce que les services et le noyau ont écrit, avec un signe pour
  les erreurs
- [Moniteur système](../programs/monitor.md) montre ce qui tourne et ce que cela consomme
- [ps](../commands/ps.md), [top](../commands/top.md), [free](../commands/free.md), [df](../commands/df.md) et [dmesg](../commands/dmesg.md) le font dans le
  terminal
