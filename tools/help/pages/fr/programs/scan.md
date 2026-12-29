<!-- Translated from English page 72336665. -->

# Numériser

Numérise des pages avec un scanner de votre réseau ou branché en USB, et les enregistre en PDF ou en
images.

1. Posez une page sur la vitre, ou une pile dans le chargeur
2. Cliquez sur « Numériser », ou appuyez sur `Enter`
3. Recommencez pour d’autres pages
4. Cliquez sur « Enregistrer… », ou appuyez sur `Ctrl+S`

- « Scanner » : un scanner trouvé rejoint la liste de lui-même
- « Depuis » : la vitre ou le chargeur. Dès qu’il y a du papier dans le chargeur, celui-ci est choisi,
  sauf si vous avez choisi autre chose
- « Résolution » : la finesse. 300 ppp conviennent aux lettres, 600 aux photos. Davantage rend les
  fichiers bien plus gros
- « Papier » : la taille de la page. « En entier » est tout ce que le scanner peut atteindre

## Les pages

Les boutons sous une page la tournent, la déplacent parmi les autres, ou la retirent.

- `Page Up`, `Page Down`: les pages, quand la page a le clavier
- `Ctrl+L`, `Ctrl+R`: tourne la page vers la gauche ou vers la droite
- `Delete`: retire la page

Dans un PDF, toutes les pages sont dans un seul fichier. En JPEG ou en PNG, chaque page devient une
image, et plusieurs reçoivent des numéros. Cela se choisit là où vous écrivez le nom.

`Escape` arrête le scanner. Quand il ne numérise pas, cette touche ferme la fenêtre, et demande
d’abord s’il y a des pages que vous n’avez pas enregistrées.

## Les mots

« Les mots peuvent être recherchés » est coché. Les mots de chaque page sont lus une fois
qu’elle est numérisée, et enregistrés dans le PDF, là où personne ne les voit. Vous pouvez ainsi
retrouver la lettre plus tard par ce qu’elle dit, en copier des parties et vous la faire lire à
voix haute. Une page qui était à l’envers dans le scanner est tournée.

Cela se passe sur votre ordinateur. Rien n’est envoyé nulle part. L’écriture à la main n’est pas
lue, et il n’y a pas de place pour des mots dans les images JPEG et PNG.

## Copies

«Imprimer…» ou `Ctrl+P` donne les pages à la fenêtre qui [imprime](print.md). Vous y choisissez
l’imprimante et le nombre de copies. Les pages numérisées des deux côtés sont imprimées des deux côtés, si
l’imprimante en est capable. Il n’est pas nécessaire d’enregistrer les pages pour cela.

## Un scanner qui demande un mot de passe

Une boîte de dialogue le demande alors. Beaucoup de scanners ne veulent qu’un mot de passe, sans nom. La
fenêtre l’oublie quand vous la fermez, et il n’est écrit nulle part. Si la boîte de dialogue dit que
d’autres pourraient lire le mot de passe, le scanner ne chiffre pas ce qu’on lui envoie. Prenez-en alors
un qui n’ouvre rien d’autre.

Si la fenêtre demande si un scanner est toujours le même, c’est qu’il présente un autre certificat
qu’avant. C’est normal s’il a été réinstallé. Si personne ne l’a fait, demandez à qui s’occupe du réseau.

## Quand aucun scanner n’est trouvé

Cela marche avec les scanners qui portent « AirPrint » ou « Mopria » sur leur carton, comme beaucoup
d’imprimantes avec scanner. Ceux qui ont besoin d’un pilote à eux ne marchent pas.

- Est-il allumé, et sur le même réseau que cet ordinateur ?
- « Ajouter un scanner… » prend son adresse. Le scanner la montre dans son menu, le plus souvent sous
  « Réseau »
- Avec un câble USB, il peut mettre quelques secondes à apparaître

Dans le terminal, il y a les commandes [scan](../commands/scan.md) et
[scanners](../commands/scanners.md). [ocr](../commands/ocr.md) lit les images que vous avez
déjà.
