<!-- Translated from English page 4c6983a3. -->

# Dossiers réseau

Ouvre des dossiers d’autres ordinateurs : de Windows, d’un NAS, et d’ordinateurs avec SSH.

La fenêtre énumère les ordinateurs de votre réseau qui ont des dossiers pour les autres. Deux clics sur
l’un d’eux montrent ses dossiers, et deux clics sur un dossier l’ouvrent. Le
[gestionnaire de fichiers](files.md) le montre alors, et chaque programme peut y ouvrir et y
enregistrer des fichiers. Dans le gestionnaire de fichiers, il est à gauche, et « Dossiers réseau… »
dans son menu « Aller » ouvre cette fenêtre.

- Un ordinateur qui n’est pas dans la liste peut s’ouvrir par son adresse, comme `smb://nas/photos` ou
  `sftp://ada@nas/srv/music`
- La première fois, un ordinateur avec SSH montre sa clé. Comparez-la à celle que l’ordinateur montre
  lui-même. On ne vous le demande qu’une fois
- « En invité » : sans nom, là où l’autre ordinateur le permet
- « Retirer de la liste » : oublie une adresse que vous aviez ouverte

Votre mot de passe n’est gardé nulle part : une fois cette fenêtre fermée, il est redemandé pour le
dossier suivant. Quand vous fermez la session, tous les dossiers sont fermés.

## Quand quelque chose ne marche pas

- **Personne n’est trouvé** : beaucoup d’ordinateurs ne disent pas qu’ils sont là. Essayez l’adresse
- **Le nom ou le mot de passe n’est pas bon** : ce qui compte est votre nom sur l’autre ordinateur. Pour
  Windows, c’est souvent l’adresse e-mail de votre compte là-bas
- **Il ne connaît que le vieux SMB 1** : ce chemin n’est pas sûr, et n’est pas proposé ici. Souvent, on
  peut en choisir un plus récent dans les réglages de l’autre ordinateur
- **Il ne répond plus** : les programmes reçoivent une erreur après quelques secondes. Le dossier marche
  de nouveau quand l’ordinateur est revenu

On ne peut pas encore partager des dossiers d’ici. Avec SSH, d’autres ordinateurs peuvent atteindre les
vôtres : voir [sshd](../commands/sshd.md). Dans un terminal, il y a
[omg-folder](../commands/omg-folder.md).
