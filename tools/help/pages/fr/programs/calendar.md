<!-- Translated from English page c779f794. -->

# Calendrier

Montre ce qui se passe et quand : rendez-vous, anniversaires, jours fériés et invitations, par
mois, par semaine, par jour ou sous forme de liste, ainsi que ce qu’il y a à faire.

- Deux clics sur un jour, ou sur une heure, y notent quelque chose. Faites glisser sur plusieurs
  jours ou plusieurs heures pour ce qui dure plus longtemps
- Faites glisser un événement vers un autre jour ou une autre heure, ou faites glisser son bord
  pour l’allonger ou le raccourcir
- Deux clics sur un événement l’ouvrent. « Répétition » est pour ce qui revient régulièrement,
  « Rappel » pour un message avant le début, même quand cette fenêtre est fermée
- Quand quelque chose se répète, on vous demande si vous voulez dire « Seulement celui-ci »,
  « Celui-ci et tous les suivants » ou « Toute la série »
- `Ctrl+Z` annule ce que vous avez fait en dernier, même une suppression

À gauche se trouvent vos calendriers. Un clic sur la case devant l’un d’eux le masque. Le bouton
droit de la souris donne accès à son nom, à sa couleur et à « Enregistrer dans un fichier… ». Les
anniversaires sont ceux de vos [contacts](contacts.md). Le bouton droit y propose « Rappels
d’anniversaire… », pour un message le jour même ou quelques jours avant.

Les heures sont celles de votre horloge. Pour un événement dans un autre pays, choisissez son
fuseau horaire : il s’affiche à l’heure qu’il est alors ici, même quand un seul des deux pays
change d’heure.

## Tâches

Une tâche est quelque chose à faire, avec ou sans date d’échéance. « Tâches », à côté du mois et de
la semaine, les montre toutes. Écrivez dans le champ du haut et appuyez sur `Enter` pour en ajouter
une. Un clic sur la case d’une tâche la marque comme terminée. Si elle se répète, elle revient pour
la fois suivante.

- Deux clics sur une tâche l’ouvrent, pour sa date, sa priorité, un rappel et des notes
- Celles qui ont une date figurent aussi dans le mois, la semaine et le jour. Faites-les glisser
  vers un autre jour
- « Avec les tâches terminées » montre aussi celles qui sont déjà cochées

## Touches

- `Ctrl+N`: un nouvel événement
- `Ctrl+Shift+N`: une nouvelle tâche
- `Space`: marque une tâche comme terminée, dans la liste des tâches
- `Up`, `Down`, `Left`, `Right`: vers un autre jour ou une autre heure. Avec `Shift`, on en choisit
  plusieurs
- `Enter`: ouvre l’événement, ou note quelque chose là où vous êtes
- `Alt+Up`, `Alt+Down`: vers l’événement précédent ou suivant
- `Page Up`, `Page Down`: le mois, la semaine ou le jour précédent ou suivant
- `Alt+1` à `Alt+5`: jour, semaine, mois, liste et tâches
- `Ctrl+T`: aujourd’hui
- `Ctrl+G`: n’importe quel autre jour
- `Ctrl+F`: rechercher
- `Ctrl+P`: imprimer

## La même chose sur votre téléphone

« Comptes… » ajoute le serveur où votre téléphone garde ses calendriers, avec votre adresse e-mail
ou le nom du serveur. Dès lors, ce que vous modifiez ici y arrive aussitôt, et ce qui est modifié
là-bas arrive ici en moins d’un quart d’heure. Sans connexion, vous pouvez continuer, et vos
modifications sont envoyées plus tard. Cela marche avec les serveurs CalDAV, comme Nextcloud,
Radicale et ceux de beaucoup de fournisseurs de messagerie. Certains demandent un mot de passe que
vous créez sur leurs pages pour un seul programme.

Google permet seulement à un programme comme celui-ci de lire, avec l’adresse secrète qu’affichent
les paramètres de son agenda ; c’est pareil chez Microsoft, avec un calendrier qui y est publié :
« S’abonner à un calendrier… » accepte une telle adresse. Cela sert aussi pour les jours fériés,
les matchs et les emplois du temps.

## Invitations

« Invités » est pour les personnes qui doivent venir. Quand vous enregistrez, on vous demande si
elles doivent recevoir un e-mail. Leur réponse revient par e-mail, et [E-mail](mail.md) la met dans
le calendrier. Il fait de même avec les invitations que d’autres vous envoient. Vous pouvez y
répondre là-bas ou ici.

« Trouver un créneau… », sous les invités, montre un jour avec une ligne pour chacun d’eux et les
heures où ils sont indisponibles, et « Prochain créneau libre » trouve le prochain moment qui
convient à tous. `Left` et `Right` avancent ou reculent d’une demi-heure, `Up` et `Down` d’un jour.
Cela marche quand votre compte est sur un serveur qui a aussi les calendriers de vos invités, comme
dans une entreprise ou une famille. Le serveur dit quand ils sont indisponibles, mais pas pourquoi.
De tous les autres, on ne sait rien.

## Impression

`Ctrl+P` imprime un mois, des semaines, des jours avec leurs heures, une liste ou vos tâches, d’un
jour à un autre. « Enregistrer en PDF… » crée un fichier à la place.

## Fichiers

« Reprendre depuis un fichier… » lit les fichiers `.ics`, que presque tous les calendriers savent
écrire. Vous pouvez aussi les déposer sur la fenêtre. Dans un terminal,
[omg-agenda](../commands/omg-agenda.md) travaille avec les mêmes calendriers.
