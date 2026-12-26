<!-- Translated from English page 87373059. -->

# Personnes et mots de passe

Plusieurs personnes peuvent utiliser l’ordinateur, chacune avec ses fichiers, ses paramètres
et ses programmes.

La première est créée au tout premier démarrage du système. Cette personne a le droit de
modifier le système. D’autres s’ajoutent à la page « Personnes » des
[paramètres](../programs/settings.md), où vous dites aussi qui d’autre en a le droit.

- Personne ne peut lire les fichiers des autres, sauf s’ils le permettent : voir
  [chmod](../commands/chmod.md).
- Votre mot de passe se change à la même page, ou avec [passwd](../commands/passwd.md).
- Un ordinateur avec une seule personne sans mot de passe démarre sans rien demander.
- La touche au logo et `L` verrouillent l’écran. Il se verrouille tout seul après dix
  minutes, si vous avez un mot de passe.

## Pour tout le système

Installer le système, les services et les fichiers des autres demandent plus de droits que
le travail de tous les jours. Les programmes demandent alors **votre** mot de passe, qui ne
vaut que pour cette fois. Dans le terminal, la commande [admin](../commands/admin.md) fait
cela :

    admin service restart sound

Ne tapez votre mot de passe que si vous venez de demander quelque chose qui en a besoin.

## Un mot de passe oublié

Quelqu’un qui a le droit de modifier le système peut vous en donner un nouveau, à la page «
Personnes ». S’il n’y a personne d’autre, les fichiers du disque ne sont accessibles que
depuis un autre système : l’écran de connexion n’offre aucun moyen de contourner le mot de
passe.
