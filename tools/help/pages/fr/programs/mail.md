<!-- Translated from English page 93abe6ba. -->

# E-mail

Lit et écrit des e-mails avec le compte que vous avez chez un fournisseur ou sur votre propre
serveur.

## Votre compte

La première fois, le programme demande votre nom, votre adresse et votre mot de passe, et cherche
les serveurs qui vont avec l’adresse. Il montre leurs noms avant d’y envoyer le mot de passe. S’il ne
les trouve pas, votre fournisseur indique leurs noms dans ses pages d’aide : cherchez « IMAP » et
« SMTP ».

- Beaucoup de fournisseurs veulent un mot de passe fait seulement pour un programme de messagerie,
  un « mot de passe d’application ». Vous le créez sur leur page, là où vous changez votre mot de
  passe. C’est le cas de Google, Apple, Yahoo et Fastmail
- Outlook.com et Hotmail ne laissent plus entrer personne avec un mot de passe, et Proton Mail
  seulement avec un programme à lui. Ils ne fonctionnent pas ici
- « Conserver le mot de passe » : il est gardé chiffré, et s’ouvre quand vous ouvrez votre session avec
  votre mot de passe. Sans cela, il vous est demandé à chaque fois

« Fichier » contient les réglages de chaque compte, et « Un autre compte… ».

## Lire

À gauche se trouvent les dossiers, avec le nombre d’e-mails que vous n’avez pas lus. L’e-mail que vous
choisissez est montré sous la liste, et compte comme lu au bout d’une seconde.

- `Up`, `Down`: un autre e-mail ; `Enter` l’ouvre dans une fenêtre à lui
- `Ctrl+J`: le suivant non lu
- `Ctrl+M`: le marque comme non lu, ou comme lu
- `Ctrl+D`: lui met une étoile, ou la retire
- `Ctrl+E`: dans l’archive, si votre fournisseur en a une
- `Delete`: à la corbeille. Ce qui y est supprimé disparaît pour de bon
- `Shift` ou `Ctrl` avec un clic en choisit plusieurs. Vous pouvez les faire glisser vers un dossier
- `F5`: cherche de nouveaux e-mails. Ils arrivent aussi d’eux-mêmes

« Rechercher » trouve des noms, des adresses et des objets pendant que vous tapez. Avec `Enter`, le
serveur cherche aussi dans les textes des e-mails.

Les e-mails que vous avez ouverts et ceux des 30 derniers jours sont sur cet ordinateur, et se lisent
sans réseau. Ce que vous en faites entre-temps est fait plus tard sur le serveur.

## Invitations

Un e-mail avec une invitation montre de quoi il s’agit, quand et où, et demande « Oui », « Peut-être »
ou « Non ». Votre réponse est envoyée à la personne qui vous invite, et avec un oui ou un peut-être
l’événement figure dans votre calendrier. Vous pouvez changer votre réponse plus tard dans le même
e-mail. Tant que vous n’appuyez sur aucun bouton, rien n’est noté, et personne n’apprend que vous
l’avez lu.

Quand quelque chose est annulé, ou que quelqu’un répond à une de vos invitations, un bouton met votre
calendrier à jour. Si l’e-mail vient de quelqu’un d’autre que l’invitation, c’est dit au-dessus des
boutons.

## Écrire

`Ctrl+N` commence un e-mail, `Ctrl+R` répond à celui qui est montré, `Ctrl+Shift+R` répond à tous ceux
qui l’ont reçu, et `Ctrl+L` le transfère. Pendant que vous tapez un nom, on vous propose des personnes
de vos contacts et celles dont vous avez reçu des e-mails ou à qui vous avez écrit : `Down` et `Enter`
en prennent une. « Ajouter l’expéditeur aux contacts », dans le menu « E-mail », garde quelqu’un.

- `Ctrl+Enter`: l’envoie. Sans réseau il attend, et part dès qu’il y en a un
- `Ctrl+S`: le garde avec vos brouillons. Ouvrez-le là pour continuer
- « Joindre un fichier… » : vous pouvez aussi faire glisser des fichiers dans la fenêtre
- « Copies… » : d’autres qui le reçoivent aussi. Personne ne voit les noms de « Copie cachée à »

Ce que vous écrivez est enregistré pendant que vous l’écrivez. Si l’ordinateur s’éteint, la fenêtre est
de nouveau là quand vous ouvrez le programme la fois suivante.

Un e-mail que le serveur refuse reste dans « En attente d’envoi », avec la raison. Ouvrez-le pour le
changer, et envoyez-le encore une fois.

## Ce qui n’est pas montré

- Les images qui ne sont pas dans l’e-mail ne sont jamais chargées : l’expéditeur verrait quand et où
  vous le lisez
- Rien de ce qui est dans un e-mail n’est exécuté, et ce qui est conçu comme une page est dessiné par un
  processus qui ne peut rien faire d’autre
- Un lien dit où il mène, et demande avant d’ouvrir le navigateur. Le nom dans le texte peut être un
  autre que celui de la page : lisez celui de la question
- Un fichier qui pourrait être un programme ne s’ouvre pas d’ici. Vous pouvez l’enregistrer si vous
  savez qui l’a envoyé et pourquoi
- Les e-mails chiffrés (PGP, S/MIME) ne peuvent pas être lus, et les signatures ne sont pas vérifiées

## Est-ce sûr ?

Ce qui va vers vos serveurs est chiffré, et un serveur doit prouver qui il est. S’il ne le peut pas, on
vous pose la question. Ne continuez que si ce serveur est le vôtre, ou si la personne qui s’en occupe
vous a donné les mêmes chiffres.

Mais ce programme et son chiffrement ont été faits comme une partie d’OMG, et personne en dehors du
projet ne les a vérifiés. Ne l’utilisez pas pour ce qui doit rester secret à tout prix.

Dans le terminal, il y a la commande [mail](../commands/mail.md).
