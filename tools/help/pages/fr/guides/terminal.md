<!-- Translated from English page 98553190. -->

# Le terminal

Une fenêtre où vous tapez des commandes, et l’ordinateur répond en lettres.

Ouvrez « Terminal » dans le lanceur. La ligne qui vous attend se termine par `$`. Tapez ceci
et appuyez sur `Enter`:

    ls

Ce sont les noms de vos fichiers. Une commande est un mot, et ce qui le suit en dit plus :
`ls -l Pictures` liste le dossier Pictures avec les tailles et les dates.

## Les dix premières

- [ls](../commands/ls.md): ce qu’il y a dans un dossier
- [cd](../commands/sh.md): entre dans un dossier : `cd Pictures`, `cd ..` en ressort, `cd`
  revient chez vous
- [pwd](../commands/pwd.md): où vous êtes
- [cat](../commands/cat.md), [less](../commands/less.md): montre un texte ; dans less, `q`
  termine
- [cp](../commands/cp.md), [mv](../commands/mv.md), [rm](../commands/rm.md): copie, déplace,
  supprime ; il n’y a pas de corbeille ici
- [mkdir](../commands/mkdir.md): crée un dossier
- [grep](../commands/grep.md): les lignes qui contiennent un mot
- [nano](../commands/nano.md): modifie un texte, ici même ; [vi](../commands/vi.md) est là aussi
- [man](../commands/man.md): la page d’une commande : `man cp`

## Taper moins

- `Tab` complète un nom, et deux fois montre ce qui est possible
- `Up` ramène la commande d’avant, `Ctrl+R` en cherche une plus ancienne
- `!!` remplace la dernière commande : `admin !!` la relance en tant qu’administrateur
- `*` remplace n’importe quelles lettres : `ls *.jpg`
- On peut faire glisser des fichiers du programme Fichiers dans le terminal

Un nom qui contient une espace a besoin de guillemets : `cat "my letter.txt"`.

## Arrêter quelque chose

- `Ctrl+C` termine le programme en cours
- `Ctrl+Z` le suspend ; `fg` le reprend, `bg` aussi, mais en arrière-plan
- `Ctrl+D` sur une ligne vide quitte

## Assembler des commandes

Ce qu’une commande écrit peut être lu par la suivante, avec `|` entre les deux. Les cinq
plus gros fichiers d’un dossier :

    du -a Pictures | sort -n -r | head -n 5

Et `>` l’écrit dans un fichier :

    ls -l > list.txt

Ce qu’il y avait dans `list.txt` est alors perdu ; `>>` écrit à la fin.

## Une commande à vous

Écrivez les lignes dans un fichier, par exemple `hello`:

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

et faites-en un programme :

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md) présente tout le langage en bref.
