<!-- Translated from English page fcaf536f. -->

# Éditeur de texte

Pour des lettres et des notes, et pour des programmes.

Il ne demande jamais s’il faut enregistrer quand vous fermez la fenêtre : un texte non
enregistré est de nouveau là la fois suivante, avec un point devant son nom, même après un
plantage. Le fichier lui-même ne change que lorsque vous l’enregistrez avec `Ctrl+S`.

## Touches

- `Ctrl+N`, `Ctrl+O`, `Ctrl+S`: un nouveau texte, en ouvre un, l’enregistre
- `Ctrl+Shift+S`: l’enregistre sous un autre nom
- `Ctrl+P`: l’[imprime](print.md), enregistré ou non
- `Ctrl+W`: ferme ce texte ; `Ctrl+Page Up`, `Ctrl+Page Down` vont aux autres
- `Ctrl+F`, `F3`: cherche, et cherche le suivant ; `Ctrl+H` remplace
- `Ctrl+G`: va à une ligne
- `Tab`, `Shift+Tab`: déplace les lignes sélectionnées vers la droite, vers la gauche
- `Ctrl+D`: la ligne encore une fois ; `Ctrl+Shift+K` la supprime
- `Alt+Up`, `Alt+Down`: déplace la ligne
- `Ctrl++`, `Ctrl+-`: plus grand, plus petit

## Pour les programmes

- `F5`: le lance ; `Ctrl+F5` avec des mots derrière son nom ; `Shift+F5` l’arrête
- `F6`: le construit
- `F7`: le vérifie, et `F8` va à l’erreur suivante ; l’enregistrement le vérifie aussi
- `Ctrl+Shift+I`: le met en ordre
- `Ctrl+/`: fait des lignes des commentaires, ou l’inverse
- `Ctrl+B`: à l’autre parenthèse

Ce que vous cherchez est un motif : `.` est n’importe quelle lettre, `[0-9]+` un nombre et
`\.` un point.

## Fichiers d’ordinateurs plus anciens

Un programme ancien écrit parfois dans un autre jeu de caractères qu’UTF-8, par exemple
Windows-1251. L’éditeur trouve lequel, l’affiche en bas et enregistre le fichier dans le
même. Si les lettres sont fausses, choisissez « Caractères » dans le menu « Fichier », puis
le jeu avec lequel elles sont correctes.
