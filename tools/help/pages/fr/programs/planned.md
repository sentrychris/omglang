<!-- Translated from English page 24c44ea6. -->

# Tâches planifiées

Vous rappelle quelque chose, ou fait quelque chose, à l’heure que vous choisissez : une fois,
ou encore et encore.

- « Ajouter… » demande quoi, et quand. Un rappel apparaît sur le bureau, et reste jusqu’à ce que
  vous le fermiez. Une commande est ce que vous taperiez dans un
  [terminal](../guides/terminal.md)
- « Changer… », ou deux clics : un autre texte ou une autre heure
- « Désactiver » : elle reste dans la liste et n’est pas faite, jusqu’à ce que vous la réactiviez
- « Faire maintenant » l’essaie. Elle est quand même faite à son heure
- `F5` : regarde de nouveau. Cela se fait aussi tout seul toutes les quelques secondes

L’ordinateur doit être allumé. Ce qui devait être fait pendant qu’il était éteint est rattrapé
dans les trois heures. Ce qui est fait « Une fois », ou « Une fois par jour, peu importe quand », est rattrapé
même très tard. Si votre session n’est pas ouverte, un rappel attend qu’elle le soit.

## Fait récemment

Ce que les tâches sont devenues. Choisissez-en une pour voir ce qu’elle a écrit. Une commande
qui marche dans le terminal et échoue ici a souvent besoin de son chemin complet, comme
`~/bin/report.sh`. Elle ne peut pas ouvrir de fenêtre.

## La même chose dans un terminal

Ce qui est fait encore et encore est une ligne dans la table de
[crontab](../commands/crontab.md), et ce qui est fait une fois est un travail de
[at](../commands/at.md). La fenêtre les montre tous, quel que soit celui qui les a écrits. Dans
la table, un commentaire au-dessus d’une ligne est son nom, et une ligne qui commence par `#`
est désactivée. [Faire des choses à des heures fixées](../guides/times.md) en dit plus.
