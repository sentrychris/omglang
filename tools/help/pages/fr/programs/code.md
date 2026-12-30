<!-- Translated from English page ab752edb. -->

# OMG Code

Pour les programmes en OMG et les projets auxquels ils appartiennent : il dit ce qui ne va pas
pendant que vous écrivez, construit les programmes, les exécute et les parcourt ligne par ligne.

« Ouvrir un dossier… » dans le menu « Fichier » ouvre un projet, « Nouveau projet… » en crée un.
Les fichiers sont à gauche. Comme dans
l’[éditeur de texte](edit.md), un texte non enregistré est de nouveau là la fois suivante.

## Pendant que vous écrivez

- `Ctrl+Space`: les noms qui pourraient suivre ; `Enter` en prend un, et ils viennent aussi tout seuls
- `Ctrl+I`: ce qu’est le nom sous le curseur ; le pointeur posé sur un nom demande la même chose
- `F8`, `Shift+F8`: le problème suivant, le précédent ; `Alt+Enter` propose de le corriger
- `Ctrl+Shift+I`: met les lignes en ordre

Une ligne rouge sous un mot est une erreur, une jaune quelque chose à regarder.

## S’y retrouver

- `F12`: là où un nom a été créé, aussi avec `Ctrl` et un clic ; `Alt+Left` revient en arrière
- `Shift+F12`: tous les endroits qui l’utilisent
- `F2`: lui donne un autre nom, dans tous les fichiers à la fois
- `Ctrl+P`: un fichier, par quelques lettres de son nom
- `Ctrl+Shift+O`, `Ctrl+T`: un nom dans ce fichier, dans tout le projet
- `Ctrl+Shift+F`, `Ctrl+Shift+H`: cherche un texte dans tous les fichiers, l’y remplace

## Exécuter

- `F5`: exécute le programme dans le débogueur ; `Ctrl+F5` l’exécute sans lui
- `F7`: le construit, en un fichier qui tourne tout seul
- `Shift+F5`: l’arrête
- `Ctrl+Shift+U`, `Ctrl+Shift+M`: ce qu’il a écrit, tous les problèmes

« Terminal » dans le menu « Affichage » a un shell dans le dossier du projet. En haut, vous choisissez le
programme à exécuter : celui que vous regardez, ou toujours le même. « Arguments… » dans le menu
« Programme », ce sont les mots derrière son nom.

## Dans le débogueur

- `F9`: un point d’arrêt sur cette ligne ; le programme s’arrête avant elle. Un clic à côté du
  numéro de la ligne fait la même chose
- `F5`: continue
- `F10`, `F11`, `Shift+F11`: passe à la ligne suivante, entre dans l’appel, sort de la procédure
- `F6`: s’arrête là où il en est

Pendant que le programme est arrêté, la barre latérale montre ses variables et qui a appelé qui, et le
pointeur sur un nom montre sa valeur. `F2` ou un double clic sur une variable la modifie. « Condition… »
dans le menu d’un point d’arrêt fait qu’il n’arrête le programme que parfois, par exemple avec `n > 100`.
Le programme s’arrête aussi sur une erreur que rien n’intercepte, avant de se terminer.
[`omg-debug`](../commands/omg-debug.md) fait la même chose dans un terminal.

## Avec git

Des couleurs à côté du texte montrent quelles lignes sont nouvelles ou modifiées depuis le dernier commit.
`Ctrl+Shift+G` donne la liste des fichiers modifiés ; marquez ceux qui vont ensemble, dites ce que vous
avez fait, et commitez avec `Ctrl+K` et `Ctrl+Enter`. Le menu « Git » a les branches et l’historique, et
envoie les commits à d’autres. La commande [git](../commands/git.md) en dit plus.
