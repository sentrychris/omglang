<!-- Translated from English page 98553190. -->

# De terminal

Een venster waarin u opdrachten typt, en de computer antwoordt in letters.

Open ‘Terminal’ in de starter. De regel die op u wacht, eindigt op `$`. Typ dit en druk op
`Enter`:

    ls

Dat zijn de namen van uw bestanden. Een opdracht is een woord, en wat erachter staat zegt
meer: `ls -l Pictures` toont de map Pictures met groottes en datums.

## De eerste tien

- [ls](../commands/ls.md): wat er in een map zit
- [cd](../commands/sh.md): gaat een map in: `cd Pictures`, `cd ..` er weer uit, `cd` naar
  huis
- [pwd](../commands/pwd.md): waar u bent
- [cat](../commands/cat.md), [less](../commands/less.md): toont een tekst; in less stopt `q`
- [cp](../commands/cp.md), [mv](../commands/mv.md), [rm](../commands/rm.md): kopieert,
  verplaatst, verwijdert; hier is geen prullenbak
- [mkdir](../commands/mkdir.md): maakt een map
- [grep](../commands/grep.md): regels waar een woord in staat
- [nano](../commands/nano.md): verandert een tekst, hier ter plekke; [vi](../commands/vi.md) is er ook
- [man](../commands/man.md): de pagina over een opdracht: `man cp`

## Minder typen

- `Tab` maakt een naam af, en twee keer laat zien wat er mogelijk is
- `Up` haalt de vorige opdracht terug, `Ctrl+R` zoekt een oudere
- `!!` staat voor de laatste opdracht: `admin !!` voert die nog eens uit als beheerder
- `*` staat voor willekeurige letters: `ls *.jpg`
- Bestanden kunt u uit het programma Bestanden naar de terminal slepen

Een naam met een spatie heeft aanhalingstekens nodig: `cat "my letter.txt"`.

## Iets stoppen

- `Ctrl+C` beëindigt het programma dat draait
- `Ctrl+Z` zet het stil; `fg` gaat ermee verder, `bg` ook, maar op de achtergrond
- `Ctrl+D` op een lege regel gaat eruit

## Opdrachten samenvoegen

Wat de ene opdracht schrijft, kan de volgende lezen, met `|` ertussen. De vijf grootste
bestanden van een map:

    du -a Pictures | sort -n -r | head -n 5

En `>` schrijft het in een bestand:

    ls -l > list.txt

Wat er in `list.txt` stond, is dan weg; `>>` schrijft aan het einde.

## Een eigen opdracht

Schrijf de regels in een bestand, bijvoorbeeld `hello`:

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

en maak er een programma van:

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md) heeft de hele taal in het kort.
