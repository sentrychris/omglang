<!-- Translated from English page 7dcbaa66. -->

# Documents

Montre des fichiers PDF : des livres, des formulaires, des diapositives, tout ce qui est fait pour
avoir partout le même aspect.

- `Page Down`, `Page Up` ou la molette : plus loin, en arrière ; `Ctrl+Page Down`, une page entière
- `Ctrl+Home`, `Ctrl+End`: la première page, la dernière
- `Ctrl+G`: à une page, par son numéro
- `Ctrl++`, `Ctrl+-` ou la molette avec `Ctrl`: plus grand, plus petit
- `Ctrl+1`: la page entière ; `Ctrl+2`: aussi large que la fenêtre ; `Ctrl+0`: comme sur papier
- `Ctrl+R`: tourne les pages. Le fichier reste comme il est
- `F9`: la table des matières et de petites images de toutes les pages, sur le côté
- `Ctrl+F`: trouve des mots ; `F3` l’endroit suivant, `Shift+F3` le précédent
- `Ctrl+C`: copie les mots que vous avez marqués avec la souris
- `Alt+Left`: retour là où vous étiez avant de suivre un lien
- `F5`: une présentation, une page après l’autre sur tout l’écran ; `Escape` la termine
- `Ctrl+P`: l’imprime, voir [Imprimer](print.md)
- `Ctrl+S`: enregistre ce que vous avez rempli ; `Ctrl+Shift+S` enregistre une copie

Chaque document s’ouvre à la page où vous l’avez laissé. Quand son fichier change, la fenêtre montre
le nouveau.

Un document verrouillé demande son mot de passe. La fenêtre ne le garde pas.

## Formulaires

Là où vous pouvez remplir quelque chose, la page est bleu clair. Cliquez là, ou allez de champ en champ
avec `Tab`. `Space` coche une case, `Enter` termine une ligne. `Ctrl+Z` annule ce que vous avez fait en
dernier.

Rien n’est dans le fichier tant que vous ne l’enregistrez pas. La fenêtre demande avant de se fermer
avec quelque chose qui n’est pas enregistré. Vous pouvez aussi imprimer un formulaire sans
l’enregistrer.

Les sommes ne sont pas calculées : remplissez-les vous-même. Un bouton qui envoie un formulaire par
internet ne fait rien ici. Enregistrez le formulaire et envoyez le fichier.

Si quelqu’un a signé le document, la fenêtre demande avant le premier changement, parce que la
signature ne vaudra peut-être plus ensuite. Certains auteurs ne permettent pas de remplir leurs
formulaires ; la fenêtre le dit.

## Sans danger à ouvrir

Un document peut venir de n’importe qui. Rien de ce qu’il contient n’est jamais exécuté, et un document
abîmé ou fait pour nuire ne peut pas entraîner la fenêtre avec lui. Un lien vers le web ne s’ouvre
qu’après une question qui montre son adresse.

## Ce qu’il ne sait pas encore faire

Il n’écrit pas de notes, et ne peut pas signer.

Dans un terminal, [pdftotext](../commands/pdftotext.md) écrit le texte d’un document,
[pdfinfo](../commands/pdfinfo.md) dit ce qu’on en sait, et [pdftoppm](../commands/pdftoppm.md) fait des
images de ses pages.
