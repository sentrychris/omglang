<!-- Translated from English page a955b7d9. -->

# Installation

Comment OMG OS passe d’une clé ou d’une image à un disque de l’ordinateur.

OMG OS peut prendre un disque entier, et **tout ce qui s’y trouve est perdu**. Ou bien il
utilise la place libre d’un disque avec Windows ou Linux et laisse le reste comme il est. Les
deux n’ont été essayés que dans des machines virtuelles, jamais sur un vrai ordinateur :
prenez-en un dont le disque peut être perdu, ou [faites d’abord une copie](files.md) de tous
les fichiers.

1. Démarrez l’ordinateur depuis la clé ou l’image.
2. Ouvrez « Installer OMG OS » dans le lanceur, ou tapez `admin omg-install` dans le terminal.
3. Choisissez le disque. Ceux qui ne conviennent pas disent pourquoi. S’il y a assez de place
   libre, choisissez si tout ce qu’il contient doit être gardé.
4. Donnez un nom à l’ordinateur, et dites où il se trouve.
5. Dites si vos fichiers doivent être chiffrés. Alors personne ne peut les lire en emportant le
   disque, et l’ordinateur demande un mot de passe à chaque démarrage. **Si vous l’oubliez, les
   fichiers sont perdus.** Cela ne peut pas être changé plus tard.
6. La dernière question montre encore une fois de quel disque il s’agit, ce qui sera perdu et
   ce qui reste, et dit quels mots il faut taper. Rien n’est écrit avant cela.

Ensuite il écrit, relit tout et compare. Retirez la clé et redémarrez. Le nouveau système
demande qui l’utilise.

Le disque doit avoir deux fois la place du système, car une [mise à
jour](../commands/omg-update.md) se met à côté de celui qui tourne, et environ 150 Mo de plus.
Les ordinateurs avec un BIOS et avec UEFI peuvent le démarrer, mais pas tant que Secure Boot
est activé : cela se désactive dans la configuration de l’ordinateur.

## À côté de Windows ou de Linux

L’ordinateur doit démarrer avec UEFI, et le disque doit avoir 1 Go ou plus qui n’appartient à
aucune partition. Avant cela :

- **Copiez vos fichiers** ailleurs. Une erreur dans la table d’un disque le rend tout entier
  illisible
- **Faites de la place**: dans Windows, le programme de gestion des disques peut réduire une
  partition. Laissez tel quel ce qui se libère
- **Gardez la clé de récupération à portée de main** si Windows chiffre son disque (BitLocker).
  Il peut la demander ensuite
- **Éteignez Windows complètement**: gardez la touche Maj enfoncée en cliquant sur le bouton.
  Sinon il ne fait que dormir, et ses fichiers sont encore ouverts

Quand l’ordinateur démarre, OMG OS montre les autres systèmes pendant cinq secondes, et un
chiffre en démarre un. Le bureau peut aussi redémarrer avec eux, là où on l’éteint.
[omg-start](../commands/omg-start.md) change l’ordre.

## Un système installé ne démarre plus

Démarrez depuis la clé, ouvrez « Installer OMG OS », choisissez le disque et « Réparer le
système qui s’y trouve ». Cela met le système de la clé à côté de celui du disque. Tout ce qui
est dans `/home` et `/etc` reste. Une version plus récente sur une clé arrive sur le disque de
la même façon.

Si la fenêtre dit au contraire que ses fichiers sont abîmés, il ne peut pas être réparé, et «
Continuer » efface le disque. Démarre-t-il encore ? Alors faites-y d’abord une
[sauvegarde](../programs/backup.md) sur une autre clé : elle dit quels fichiers n’ont pas pu
être sauvegardés. Ensuite, installez de nouveau OMG OS et reprenez vos fichiers dans la
sauvegarde.

[omg-install](../commands/omg-install.md) dit ce qui est possible dans le terminal.
