<!-- Translated from English page 7a98ea17. -->

# Écrire des programmes

Le langage de ce système s’appelle OMG, et tout ce qu’il faut pour s’en servir est installé.

Écrivez ceci avec l’[éditeur de texte](../programs/edit.md) dans un fichier `hello.omg` :

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` l’exécute, et le terminal aussi :

    omg hello.omg

`omg --build hello.omg hello` en fait un programme qui tourne tout seul.

## Le langage en une minute

- `alloc x := 1` crée une variable, `x := 2` la change
- `emit x` écrit une ligne
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` est une liste, `{name: "Ada", age: 36}` un dictionnaire : `d.name`
- `f"{name} is {age}"` met des valeurs dans un texte
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` l’un des deux
- `try { } except e { }`, et `raise ValueError("no")`
- `# ...` est pour qui le lit

On peut écrire les types, et ils sont alors respectés : `proc add(a: Int, b: Int): Int`.

## Modules

    import "std/str" as str
    emit str.split("a,b,c", ",")

Il y a dans `/bin/std` des modules pour les textes, les listes, les fichiers, les chemins, les autres programmes, les
nombres, JSON, TOML, CSV, les expressions régulières, les tests et plus encore. Chacun dit à son début ce qu’il
contient.

## Trouver les erreurs

- `omg --check hello.omg` les cherche sans l’exécuter, et l’éditeur le fait chaque fois que vous
  enregistrez
- Une erreur pendant l’exécution dit le fichier, la ligne, et qui a appelé qui
- `omg` seul permet d’essayer des choses, ligne par ligne
- `omg --profile hello.omg` dit où passe le temps
- `omg --test tests` exécute des tests : voir [omg](../commands/omg.md)

Pour les programmes de plusieurs fichiers, il y a [OMG Code](../programs/code.md). Il dit ce qui ne va pas
pendant que vous écrivez, et parcourt un programme ligne par ligne.

## Un programme pour le bureau

Le lanceur l’affiche quand il y a un fichier `~/.local/share/applications/hello.desktop` :

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

Et une page de cette aide est un fichier texte dans
`~/.local/share/omg/help/en/programs/hello.md`.
