<!-- Translated from English page 6cd4b5ca. -->

# Clés USB

Ouvre, éjecte, efface et chiffre les clés USB qui sont branchées.

Choisissez-en une dans la liste et cliquez sur un des boutons en dessous :

- **Afficher les fichiers**: ouvre la clé dans [Fichiers](files.md)
- **Éjecter**: écrit tout et dit quand la clé peut être retirée, ou qu’un programme l’utilise
  encore
- **Ouvrir…**: pour une clé chiffrée, après son mot de passe. Si Windows l’a chiffrée
  (BitLocker), sa clé de récupération l’ouvre aussi, et ses fichiers ne peuvent qu’être lus
- **Mot de passe…**: donne un autre mot de passe à une clé chiffrée
- **Effacer…**: remet la clé à neuf. **Tout ce qui s’y trouve est perdu.** Un nom et le format
  sont demandés

Le format est FAT32 ou exFAT. Tous les appareils savent lire FAT32, mais un fichier peut y
avoir 4 Go au plus. exFAT accepte des fichiers de toute taille, et les vieux appareils ne le
connaissent pas.

Avec « La chiffrer avec un mot de passe », personne ne peut lire la clé sans connaître le mot
de passe. OMG OS et Linux peuvent l’ouvrir, Windows non. **Si vous oubliez le mot de passe, les
fichiers sont perdus.**

Effacer n’enlève pas les anciens fichiers, seulement ce qui dit où ils sont. Quelqu’un qui a
les bons outils peut les retrouver, sauf si la clé était déjà chiffrée.

Dans le terminal, [omg-sticks](../commands/omg-sticks.md) fait la même chose.
