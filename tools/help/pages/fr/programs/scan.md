<!-- Translated from English page ef7e0d4e. -->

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

## Quand aucun scanner n’est trouvé

Cela marche avec les scanners qui portent « AirPrint » ou « Mopria » sur leur carton, comme beaucoup
d’imprimantes avec scanner. Ceux qui ont besoin d’un pilote à eux ne marchent pas.

- Est-il allumé, et sur le même réseau que cet ordinateur ?
- « Ajouter un scanner… » prend son adresse. Le scanner la montre dans son menu, le plus souvent sous
  « Réseau »
- Avec un câble USB, il peut mettre quelques secondes à apparaître

Dans le terminal, il y a les commandes [scan](../commands/scan.md) et
[scanners](../commands/scanners.md).
