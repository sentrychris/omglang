<!-- Translated from English page 1267be56. -->

# Le réseau

Comment l’ordinateur arrive sur le réseau, et qui peut l’appeler.

Avec un câble vers un routeur, il n’y a rien à faire : le routeur donne une adresse à l’ordinateur. Sans câble,
il y a le Wi-Fi, avec les cartes et les adaptateurs que OMG OS connaît.

- La page « Réseau » des [paramètres](../programs/settings.md) montre comment l’ordinateur est connecté. C’est
  là aussi que vous lui donnez une adresse à la main, si quelqu’un vous l’a demandé.
- Le [navigateur web](../programs/browser.md) ouvre des pages.
- Quand cela ne marche pas, voir [Quand quelque chose ne va pas](trouble.md).

## Réseaux sans fil

Avec une carte ou un adaptateur Wi-Fi que OMG OS connaît, il y a un signe dans la barre. Un clic dessus montre les réseaux
qui sont là ; choisissez le vôtre, tapez son mot de passe, et l’ordinateur s’y connecte désormais tout seul. « Oublier »
lui fait oublier le réseau et le mot de passe. La page « Réseau » des paramètres a la même liste, et dans le terminal c’est
[omg-wifi](../commands/omg-wifi.md).

- L’ordinateur en connaît deux sortes jusqu’ici : les Intel Wireless-AC 9461, 9462 et 9560, AX101, AX201 et AX211 dans les
  portables avec un processeur Intel de la 10e à la 14e génération et les AX200 et AX210 dans tout ordinateur, et les adaptateurs USB avec la puce MT7601U. **Une vraie 9461 a rejoint un seul réseau
  jusqu’ici**, le partage de connexion d’un téléphone ; personne n’a essayé d’adaptateur USB. Dites-nous, s’il vous plaît,
  comment cela s’est passé avec le vôtre.
- Les deux ont besoin d’un fichier de leur fabricant. OMG OS l’a, il n’y a donc rien à faire.
- WPA2 et WPA3 avec un mot de passe fonctionnent, et les réseaux sans mot de passe. Ceux des entreprises, où chacun a un nom et
  un mot de passe, pas encore, et WEP jamais : il ne protège rien.
- Quand un câble est aussi branché, c’est le câble qui sert.

**Le mot de passe est juste, et l’ordinateur n’entre pas.** Cochez « Afficher le mot de passe » et regardez-le. « Clavier », à
côté, dit quelles touches l’ordinateur pense que vous avez : sur un autre clavier, `@`, `"` et `#` sont ailleurs. Certains
réseaux, dans des immeubles et des hôtels, ne laissent entrer que les appareils qu’ils connaissent. La page « Réseau » des
paramètres montre l’adresse MAC à saisir là-bas, dans leur application ou sur leur page.

## Qui peut appeler

Les autres ordinateurs ne peuvent rien commencer avec celui-ci : tous sont refusés, et seul un ping du même réseau reçoit une
réponse. Cela ne change rien à ce que vous commencez vous-même, comme ouvrir une page.

Un programme que d’autres doivent atteindre a besoin d’une règle. Celui-ci, `hello.omg`, répond une ligne à tout navigateur
web :

    ;;;omg
    alloc door := tcp_listen("0.0.0.0", 8000)
    loop true {
        alloc caller := tcp_accept(door)
        tcp_write(caller, string_bytes("HTTP/1.0 200 OK\r\n\r\nHello\n"))
        tcp_close(caller)
    }

Lancez-le avec `omg hello.omg`. La page « Pare-feu » des paramètres a le bouton « Ajouter… » : choisissez « Un autre port » et
tapez 8000. Dans un second terminal, c’est

    admin firewall allow tcp 8000 from network

Les autres ordinateurs de la maison le trouvent maintenant à `http://ADDRESS:8000`, avec l’adresse que montre la page « Réseau »
des paramètres.

La page donne la liste des règles et, en dessous, qui a voulu atteindre un programme ici et a été refusé ; la commande est
[firewall](../commands/firewall.md). `admin firewall remove 1` retire la première règle.

Pour vous connecter à cet ordinateur depuis un autre, ou pour copier des fichiers, activez « D’autres peuvent se connecter ici »
sur la page « Connexion à distance » des paramètres. Cela ouvre aussi le pare-feu pour cela, et dit quoi taper sur l’autre
ordinateur. Voir aussi [sshd](../commands/sshd.md).
