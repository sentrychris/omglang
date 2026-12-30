<!-- Translated from English page db183d46. -->

# Quand quelque chose ne va pas

Ce que vous pouvez essayer, et où regarder.

## Un programme ne répond pas

Après cinq secondes, sa fenêtre pâlit et un message demande s’il faut l’arrêter. Son bouton dans la
barre a « Arrêter le programme » dans le menu du bouton droit. Le
[moniteur système](../programs/monitor.md) peut arrêter tout ce qui est à vous, et
[kill](../commands/kill.md) aussi, dans le terminal. Ce qui n’y était pas enregistré est perdu ;
l’éditeur de texte garde tout de même votre texte.

## Le bureau ne répond pas

`Ctrl+Alt+Backspace` l’arrête avec tous les programmes qui s’y trouvent, et ramène à l’écran de
connexion.

## L’ordinateur ne démarre pas après une mise à jour

Démarrez-le encore une fois : après un essai manqué, le système d’avant la mise à jour revient de
lui-même. Pour choisir à la main, gardez la barre d’espace enfoncée pendant que l’ordinateur démarre.
Si aucun des deux ne démarre, [une clé USB répare le disque](install.md).

## Le disque est plein

Videz la corbeille, et regardez avec [Espace disque](../programs/space.md) ce qui est gros. Tant
qu’il n’y a plus de place, les programmes ne peuvent rien enregistrer.

## La mémoire est pleine

Les programmes et ce qu’ils ont d’ouvert ont besoin de mémoire. Quand il en reste peu, un message le dit
et nomme le programme qui en a le plus : fermez-le, ou fermez une partie de ce qui y est ouvert. Quand il
n’en reste plus du tout, le système arrête le programme qui en a le plus, et un message dit lequel c’était.
Le [moniteur système](../programs/monitor.md) montre combien chacun en a.

## Pas de réseau

La page « Réseau » des paramètres dit ce que l’ordinateur sait. Dans le terminal :

    cat /proc/net/status

- `card none`: il n’y a pas de carte réseau, ou OMG OS ne la connaît pas.
- `link down`: regardez le câble.
- Wi-Fi : [omg-wifi](../commands/omg-wifi.md) dit où il en est et ce qui a échoué en dernier.
- `state asking`: le routeur n’a pas encore donné d’adresse. Est-il allumé ?
- `state taken`: un autre ordinateur a l’adresse qui a été tapée à la main.
- Une page ne s’ouvre pas par son nom, mais d’autres oui : c’est le serveur qui est absent, pas
  votre réseau.
- D’autres ne peuvent pas joindre un programme d’ici : il lui faut une règle, voir
  [Le réseau](network.md).

## Un appareil Bluetooth ne se connecte pas

Maintenez son bouton Bluetooth, ou celui de mise en marche, jusqu’à ce qu’un voyant clignote :
alors seulement les autres peuvent le trouver. Appuyez ensuite sur « Chercher des appareils » à la
page « Bluetooth » des réglages. La même page dit si l’adaptateur de l’ordinateur ne fonctionne
pas, et pourquoi. Si l’appareil a été connecté entre-temps à un autre ordinateur, choisissez «
Oublier… » et connectez-le de nouveau. Le mot de passe d’un disque chiffré est demandé avant que
Bluetooth soit là : il faut pour cela le clavier de l’ordinateur, ou un clavier avec un câble.
Un casque connecté à un téléphone ne répond souvent à personne d’autre : déconnectez-le d’abord là-bas.

## Pas de son

Est-il coupé ? La barre a un signe avec un haut-parleur, et dedans un curseur pour chaque
programme. Si le signe manque, aucune carte son n’a été trouvée, ou le service s’est arrêté :
`service log sound` dit pourquoi, et `admin service restart sound` le relance.

## Les autres ne m’entendent pas

Cliquez sur « Essayer le micro » à la page « Son » des paramètres, et parlez : la barre à côté doit
bouger. Si elle bouge à peine, déplacez vers la droite le curseur au-dessus. S’il y a plusieurs micros,
choisissez le bon. Certains casques ont leur propre interrupteur. Tant qu’un programme écoute, un micro
rouge se trouve dans la barre au bord de l’écran, et un clic dessus dit lequel c’est.

## Les mauvaises lettres

Choisissez votre clavier à la page « Clavier » des paramètres. Sur les claviers à deux alphabets, le
signe dans la barre dit lequel est actif.

## Une commande dit « Permission denied »

Le fichier appartient à quelqu’un d’autre. `ls -l` dit à qui. Pour les fichiers du système
lui-même, il y a [admin](../commands/admin.md).

## Quelqu’un devrait y jeter un œil

Voici ce qui en dit le plus à quelqu’un qui connaît le système :

    uname -a
    dmesg > kernel.txt
    service > services.txt

On peut les envoyer comme fichiers. Lisez-les avant : les noms de vos fichiers et de vos programmes
peuvent s’y trouver.
