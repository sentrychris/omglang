<!-- Translated from English page 13d86247. -->

# Planifier une tâche ponctuelle ou répétée

L’ordinateur peut faire quelque chose pour vous à l’heure que vous choisissez, une fois ou encore et encore,
même quand vous n’êtes pas connecté. Pour cela, il doit être allumé.

## Une fois

[at](../commands/at.md) prend des commandes et les exécute plus tard. Tapez ceci dans un
[terminal](terminal.md), et terminez la liste des commandes par `Ctrl+D` :

    at 5pm
    cp -r ~/documents ~/copy

`atq` montre ce qui attend, et `atrm` le retire.

## Encore et encore

[crontab](../commands/crontab.md) tient un tableau avec une ligne pour chaque tâche. Ceci l’ouvre
dans un éditeur :

    crontab -e

Une ligne commence par la minute, l’heure, le jour, le mois et le jour de la semaine, et `*` veut dire
« toujours ». La commande suit :

    30 9 * * mon-fri  sh ~/bin/report.sh
    @daily            sh ~/bin/tidy.sh

La première est exécutée les jours ouvrés à neuf heures et demie, et seulement si l’ordinateur est allumé à ce
moment ou au plus trois heures après. La seconde est exécutée une fois par jour, et elle est rattrapée si
l’ordinateur était éteint.

`crontab --next` dit quand chacune commence la prochaine fois ; vous voyez ainsi si une ligne veut dire ce que
vous voulez.

## Ce que cela a donné

Rien n’apparaît à l’écran. Ce que les commandes écrivent est dans un fichier à votre nom :

    less /var/log/cron/ada.log

Si quelque chose marche dans le terminal et pas à son heure, c’est peut-être un programme qui n’est pas dans
`/bin`, `/usr/bin`, `/opt/bin` ou `~/.local/bin` : écrivez son chemin complet dans le tableau.

## Quand l’heure change

Les heures sont celles de l’horloge de votre bureau. Une tâche à deux heures et demie vient à trois heures la
nuit où cette heure n’existe pas, et une seule fois la nuit où elle revient deux fois.
