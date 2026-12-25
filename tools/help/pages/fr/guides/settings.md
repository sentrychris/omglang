<!-- Translated from English page 744ff60f. -->

# Paramètres

Les couleurs, la taille, le clavier, l’horloge, le son, le réseau et les personnes sont dans une
seule fenêtre, que le lanceur appelle Paramètres.

Ce que vous changez compte tout de suite, et pour vous seulement. Le réseau et la liste des
personnes appartiennent à l’ordinateur : le programme y demande donc votre mot de passe.

- **Tout est trop petit** : la page « Apparence » agrandit tout, jusqu’à trois fois.
- **Difficile à voir, à entendre ou à presser** : la page « Accessibilité ». Voir
  [Voir, entendre et manipuler](access.md).
- **La mauvaise langue** : la page « Langue ». Le bureau change tout de suite, un programme
  quand il est relancé.
- **Clair ou sombre**, et une couleur ou une image pour le fond : « Apparence » aussi.
- **Les mauvaises lettres** s’affichent : la page « Clavier » a une liste de 116 claviers. Voir
  [Langues et claviers](languages.md).
- **L’horloge se trompe de quelques heures** : choisissez votre lieu à la page « Date et heure ».
  Quand c’est l’heure même qui est fausse, `admin date -s "2026-12-25 18:30"` la règle dans le
  terminal.
- **Pas de réseau** : voir [Quand quelque chose ne va pas](trouble.md).
- **L’écran se verrouille** après dix minutes sans une touche, pour ceux qui ont un mot de
  passe. « Apparence » ne permet pas encore de le changer : écrivez `lock = 30` dans le fichier
  ci-dessous pour une demi-heure, ou `0` pour jamais.

Tout cela est dans le fichier `~/.config/omg/desktop.toml`, que vous pouvez aussi modifier avec un
éditeur. Une seconde plus tard, le bureau l’a vu.
