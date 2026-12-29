<!-- Translated from English page 00211888. -->

# Logiciels

Trouve des programmes, les installe, apporte de nouvelles versions et les supprime.

Les programmes viennent de sources. Une source est tenue par quelqu’un : un ami, une école,
un projet. OMG OS n’en apporte aucune : la première chose à faire est donc d’en ajouter une,
avec le bouton « Ajouter une source… ». Il demande un nom de votre choix et l’adresse que
l’on vous a donnée.

Un programme installé peut faire tout ce que vous pouvez faire, y compris lire et supprimer
vos fichiers. S’il est installé pour tous, cela vaut pour les fichiers de chacun. N’ajoutez
que des sources de personnes à qui vous faites confiance. Quand une source est ajoutée, vous
voyez sa clé : comparez-la à celle que son propriétaire vous a indiquée par un autre moyen.

- Cliquez sur un programme pour en savoir plus, puis sur « Installer »
- « Installés », à gauche, montre ce que vous avez. Un nombre à côté dit combien ont une
  version plus récente, et « Tout mettre à jour » les apporte
- « Supprimer… » enlève un programme. Ce que vous avez fait avec lui reste
- « Installer pour tous… » existe pour ceux qui ont le droit de modifier le système, et
  demande le mot de passe. Tous ceux qui utilisent l’ordinateur ont alors le programme
- `Ctrl+F` va au champ de recherche
- `F5` cherche de nouveaux programmes et de nouvelles versions

Un programme est construit sur votre ordinateur à partir de son code source, ce qui peut
prendre une minute. Vous pouvez fermer la fenêtre ou l’arrêter : rien n’a alors changé.

Ce que vous installez avec « Installer » n’est que pour vous, dans le dossier `.local` de
votre dossier personnel. Ce qui est installé pour tous se trouve dans `/opt`, et seuls ceux
qui ont le droit de modifier le système peuvent le mettre à jour ou le supprimer. Les deux
sont tout de suite dans le lanceur. Dans un terminal, la commande
[omg-pkg](../commands/omg-pkg.md) fait la même chose.
