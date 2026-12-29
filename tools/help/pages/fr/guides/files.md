<!-- Translated from English page 037999ab. -->

# Fichiers et dossiers

Ce que vous faites se trouve dans votre dossier personnel, et le programme Fichiers le montre.

Chacun a le sien : `/home/ada` appartient à Ada, et personne d’autre ne peut y regarder. Dans
le terminal, `~` le désigne. Les nouveaux textes, les images de l’écran et ce que vous
extrayez s’y trouvent aussi.

- **Trouver quelque chose** : `Ctrl+F` dans [Fichiers](../programs/files.md) cherche les noms
  dans le dossier ouvert et dans tous ceux qu’il contient. « Chercher aussi dans les fichiers »,
  dans le menu Affichage, cherche les textes d’après leur contenu.
- **Récupérer quelque chose** : ce que vous jetez est dans la corbeille, à gauche dans
  Fichiers, jusqu’à ce que vous la vidiez. Faites-le glisser dehors, ou choisissez « Remettre à
  sa place » avec le bouton droit. `Ctrl+Z` annule la dernière chose que vous avez faite.
- **Choisir un autre programme** pour une sorte de fichier : bouton droit, « Ouvrir avec »,
  « Autre programme », puis « Toujours l’utiliser pour ce type de fichier ».
- **Extraire une archive** (`.zip`, `.tar.gz` et d’autres) : deux clics dessus, ou « Extraire
  ici ». « Compresser » en crée une.
- **Faire de la place** : [Espace disque](../programs/space.md) montre ce qui en prend le plus.
  Ce qui est dans la corbeille prend de la place jusqu’à ce qu’elle soit vidée.

## Clés USB

Une clé USB apparaît un instant après avoir été branchée : Fichiers la montre à gauche, et ses
fichiers sont dans `/media`. Avant de la retirer, cliquez là sur son nom avec le bouton droit
et choisissez « Éjecter » : un message dit quand tout est écrit.

Les clés et les cartes mémoire sont en FAT32 ou en exFAT, que le système sait lire et écrire. Les
fichiers de Windows (NTFS) et de Linux (ext4, btrfs, XFS) ne peuvent qu’être lus. Ceux de Windows peuvent
être modifiés après un clic sur « Autoriser les modifications... », dans le même menu que
« Éjecter ». Si une clé est chiffrée, le bureau demande son mot de passe.

[Clés USB](../programs/sticks.md) efface une clé et la chiffre.

## Appareils photo et téléphones

Branchez l’appareil avec un câble USB et choisissez "Montrer ses fichiers" dans le message qui
apparaît, ou son nom à gauche dans Fichiers. Un téléphone doit être déverrouillé, et il demande à
quoi sert le câble : choisissez le transfert de fichiers, quel que soit le nom que lui donne votre
téléphone. Copiez vos photos de là dans votre propre dossier, comme n’importe quels fichiers.

Les photos de la plupart des appareils et des téléphones sont dans le dossier `DCIM`. Les
téléphones acceptent aussi des fichiers, la plupart des appareils photo non. Si vous avez copié
quelque chose sur un téléphone, choisissez "Éjecter" dans le menu de son nom avant de le débrancher.

Il n’y a pas de corbeille sur ces appareils : le programme demande avant d’y supprimer quelque
chose définitivement.

## Sauvegardes

Un disque peut tomber en panne et un ordinateur être volé. [Sauvegardes](../programs/backup.md)
garde d’anciennes versions de vos fichiers sur une clé, aussi de lui-même chaque fois que la
clé est branchée, et récupère des fichiers un par un.

## Les fichiers cachés

Les noms qui commencent par un point ne sont pas montrés. Les programmes y gardent leurs
réglages, la plupart dans `~/.config`. `Ctrl+H` les montre.

## Dans le terminal

[ls](../commands/ls.md) montre ce qu’il y a dans un dossier, [cp](../commands/cp.md) copie,
[mv](../commands/mv.md) déplace et renomme, [find](../commands/find.md) cherche des fichiers et
[grep](../commands/grep.md) des mots dedans. [rm](../commands/rm.md) supprime tout de suite : il
ne connaît pas la corbeille.
