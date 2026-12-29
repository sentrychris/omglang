<!-- Translated from English page 4783ea64. -->

# Paramètres

Les couleurs, la taille, le clavier, l’horloge, le son, le réseau et les personnes sont dans une
seule fenêtre, que le lanceur appelle Paramètres.

Ce que vous changez compte tout de suite, et pour vous seulement. Le réseau, l’heure, le pare-feu et la liste des
personnes appartiennent à l’ordinateur : le programme y demande donc votre mot de passe.

- **Tout est trop petit** : la page « Apparence » agrandit tout, jusqu’à trois fois.
- **Difficile à voir, à entendre ou à presser** : la page « Accessibilité ». Voir
  [Voir, entendre et manipuler](access.md).
- **La mauvaise langue** : la page « Langue ». Le bureau change tout de suite, un programme
  quand il est relancé.
- **Clair ou sombre**, et une couleur ou une image pour le fond : « Apparence » aussi.
- **Les mauvaises lettres** s’affichent : la page « Clavier » a une liste de 118 claviers. Voir
  [Langues et claviers](languages.md).
- **L’horloge se trompe de quelques heures** : choisissez votre lieu à la page « Date et heure ».
  Quand c’est l’heure même qui est fausse, « Régler la date et l’heure… » sur la même page la règle. Avec un réseau,
  ce n’est pas nécessaire : des serveurs y disent quelle heure il est.
- **Un autre nom pour l’ordinateur** : la page « Cet ordinateur ». D’autres sur le réseau le trouvent par ce
  nom.
- **Travailler ici depuis un autre ordinateur** : la page « Connexion à distance ».
- **D’autres doivent atteindre un programme ici** : la page « Pare-feu ». Voir
  [Le réseau](network.md).
- **Un clavier, une souris ou un casque sans fil** : la page « Bluetooth » les trouve et les connecte.
- **Pas de réseau** : voir [Quand quelque chose ne va pas](trouble.md).
- **L’écran se verrouille** après dix minutes sans une touche, pour ceux qui ont un mot de
  passe. « Apparence » ne permet pas encore de le changer : écrivez `lock = 30` dans le fichier
  ci-dessous pour une demi-heure, ou `0` pour jamais.

Tout cela est dans le fichier `~/.config/omg/desktop.toml`, que vous pouvez aussi modifier avec un
éditeur. Une seconde plus tard, le bureau l’a vu.
