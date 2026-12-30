<!-- Translated from English page b4959e02. -->

# Tableur

Pour les tableaux qui calculent : un budget, des notes, des heures, ce que coûte un voyage.

Il ouvre et enregistre les fichiers de Microsoft Excel depuis 2007 (`.xlsx`) et de LibreOffice
(`.ods`), ainsi que les tableaux en texte brut (`.csv`). « Enregistrer en PDF… », dans le menu
« Fichier », fait des pages qui ont le même aspect sur tous les ordinateurs.

## Formules

Ce qui commence par `=` est une formule. Elle montre son résultat, et le recalcule quand une cellule
dont elle se sert est modifiée.

- `=B2*C2`: ce qui est dans `B2` fois ce qui est dans `C2`
- `=SUM(B2:B9)`: tous les nombres de `B2` à `B9` additionnés. `Alt+=` l’écrit pour vous
- `=IF(D2>100, "much", "little")`: une chose ou l’autre
- `=Prices!B2`: une cellule de la feuille « Prices »

Vous n’avez pas besoin de taper les noms des cellules : cliquez sur les cellules pendant que vous
écrivez la formule, ou faites glisser la souris sur plusieurs. Quand vous tapez les premières
lettres d’une fonction, une liste montre celles qui conviennent. « Fonction… », dans le menu
« Insérer », les a toutes et les cherche d’après ce qu’elles font. Leurs noms sont les noms anglais
dans toutes les langues.

Là où l’on écrit `1,5` pour un et demi, un `;` se met entre les parties d’une fonction :
`=ROUND(B2; 2)`.

Une formule copiée à un autre endroit y utilise d’autres cellules : une ligne plus bas, elle prend
celles d’une ligne plus bas. Un `$` l’en empêche : `$B$1` est `B1` partout. `F4` le met pour vous.

Ce que dit une cellule quand le calcul est impossible :

- `#DIV/0!`: quelque chose est divisé par zéro
- `#NAME?`: il n’y a pas de fonction ni de nom comme celui-là
- `#REF!`: la cellule en question a été supprimée
- `#VALUE!`: il y a un texte là où il faut un nombre
- `#N/A`: ce qui est cherché n’a pas été trouvé
- `#SPILL!`: le résultat a besoin de plusieurs cellules, et l’une d’elles n’est pas vide

## Touches

- `Enter`, `Tab`: valide et continue, vers le bas ou sur le côté ; avec `Shift` dans l’autre sens
- `F2`: modifie ce qui est dans la cellule ; `Escape` laisse tout comme avant
- `Alt+Enter`: une nouvelle ligne dans la cellule
- `Ctrl+Enter`: écrit la même chose dans toutes les cellules sélectionnées
- `Ctrl` avec une flèche : jusqu’au bout du tableau ; avec `Shift`, tout est sélectionné jusque-là
- `Ctrl+Space`, `Shift+Space`: toute la colonne, toute la ligne ; `Ctrl+A` le tableau
- `Ctrl+D`, `Ctrl+R`: copie la première cellule vers le bas, ou sur le côté
- `Ctrl+Shift+V`: colle seulement les valeurs
- `Ctrl+Z`, `Ctrl+Y`: annule ce que vous venez de faire, et le refait
- `Ctrl+F`, `F3`: cherche, et cherche le suivant ; `Ctrl+H` remplace
- `Ctrl+G`: va à une cellule, comme `C200`
- `Ctrl+Page Down`, `Ctrl+Page Up`: la feuille suivante, la précédente
- `Ctrl+1`: tout ce qui concerne l’aspect des cellules
- `Ctrl+B`, `Ctrl+I`, `Ctrl+U`: gras, italique, souligné
- `Ctrl++`, `Ctrl+-`: ajoute des cellules, supprime des cellules
- `Ctrl+;`: la date du jour
- `F6`: du tableau aux outils, à la barre de formule et aux feuilles, et retour

## Avec la souris

Faites glisser la souris sur des cellules pour les sélectionner. Leur somme est en bas de la
fenêtre. Tirez le petit carré au coin des cellules sélectionnées pour continuer la série : `1` et
`2` deviennent 3, 4, 5, une formule est copiée, une date avance jour après jour. Tirez le bord de la
sélection pour la déplacer.

Tirez la ligne entre deux lettres, en haut, pour élargir une colonne. Deux clics à cet endroit lui
donnent juste la largeur qu’il lui faut.

## Tri et filtres

Le menu « Données » trie un tableau d’après la colonne où vous êtes, ou, avec « Trier… », d’après
trois colonnes au plus. « Filtre » met un bouton sur chaque colonne. Sa liste dit quelles lignes
sont affichées, et les autres sont seulement masquées : « Afficher toutes les lignes » les fait
revenir. Dans la première ligne, `Alt+Down` ouvre cette liste. Dans les autres cellules, ces touches
proposent les textes qui sont déjà dans la colonne.

« Garder lignes et colonnes visibles », dans le menu « Affichage », retient ce qui est au-dessus et
à côté de la cellule où vous êtes : les noms des colonnes restent quand vous descendez.

## Mise en forme conditionnelle

Les cellules peuvent prendre une couleur d’après ce qu’elles contiennent : rouge pour tout ce qui
est en dessous de zéro, ou vert pour les dix plus grandes valeurs. Sélectionnez les cellules et
choisissez « Nouveau… » sous « Mise en forme conditionnelle », dans le menu « Format ». Vous y dites
quand elle s’applique et quel aspect ont alors les cellules. Quand une valeur change, sa couleur
change aussi. Le même menu propose également :

- « Couleurs du plus petit au plus grand » : les petites valeurs ont une couleur, les grandes une
  autre, et le reste une teinte intermédiaire
- « Barres selon la valeur » : une barre dans chaque cellule
- « Petites images » : une flèche, un feu ou un drapeau qui montre si la valeur est grande ou petite

Avec une formule, la couleur peut dépendre d’une autre cellule. Pour les cellules `A2` à `D9`,
`=$C2>100` colore toute une ligne quand sa cellule de la colonne `C` est supérieure à 100. La
formule est celle de la première cellule, et les autres utilisent les cellules qui leur
correspondent, comme quand on la copie.

« Toutes celles de cette feuille… » en montre la liste, pour les modifier ou les supprimer. Quand
deux d’entre elles s’appliquent à une même cellule, la plus haute dans la liste compte en premier ;
« Déplacer vers le haut » et « Déplacer vers le bas » changent leur ordre.

## Impression

« Page… », dans le menu « Fichier », a le papier, ce qui figure en haut et en bas de chaque page, et
les lignes qui reviennent sur chaque page. « Ajuster au nombre de pages » y rend un tableau large
assez petit pour tenir sur une seule. Une feuille peut aussi être [imprimée](print.md) en partie :
sélectionnez d’abord des cellules, et choisissez « Seulement les cellules sélectionnées ».

## Fichiers d’autres programmes

D’autres programmes savent faire des choses que celui-ci ne sait pas, comme des graphiques. Quand un
fichier en contient, une ligne au-dessus du tableau les nomme. Elles sont encore dans le fichier
jusqu’à ce que vous l’enregistriez.

Quand quelque chose serait perdu, la fenêtre dit quoi avant d’enregistrer. Enregistrez alors sous un
autre nom, et le premier fichier reste comme il est. Un fichier `.csv` ne garde qu’une seule
feuille, et seulement ce que montrent les cellules, sans formules ni couleurs.

Quand un fichier `.csv` s’affiche mal, choisissez « Format du fichier texte… » dans le menu
« Fichier ». Vous y dites ce qui se trouve entre les colonnes, et quels caractères il utilise.

## Sans danger à ouvrir

Un classeur peut venir de n’importe qui. Ses macros ne sont jamais exécutées, une formule ne peut ni
lancer des programmes ni chercher quoi que ce soit sur Internet, et une formule dans un fichier
`.csv` reste un texte. Un lien ne s’ouvre qu’après une question qui montre son adresse.

## Après un plantage

Ce que vous n’avez pas enregistré est gardé toutes les quelques secondes. Si le programme ou
l’ordinateur s’arrête, le classeur est de nouveau là la prochaine fois que vous ouvrez le tableur.
Enregistrez-le alors si vous voulez le garder.

## Ce qu’il ne sait pas encore faire

Il ne trace pas de graphiques, n’affiche pas d’images et n’a pas de tableaux croisés dynamiques. Il
ne connaît pas les règles pour ce qui peut être saisi. Les classeurs d’avant 2007 (`.xls`) et ceux
avec un mot de passe ne peuvent pas être ouverts.
