<!-- Translated from English page 98553190. -->

# Terminal

Okno, w którym wpisujesz polecenia, a komputer odpowiada literami.

Otwórz „Terminal” na liście programów. Wiersz, który na ciebie czeka, kończy się znakiem
`$`. Wpisz to i naciśnij `Enter`:

    ls

To są nazwy twoich plików. Polecenie jest słowem, a to, co po nim, mówi więcej:
`ls -l Pictures` wypisuje folder Pictures z rozmiarami i datami.

## Pierwsze dziesięć

- [ls](../commands/ls.md): co jest w folderze
- [cd](../commands/sh.md): wchodzi do folderu: `cd Pictures`, `cd ..` z powrotem, `cd` do
  domu
- [pwd](../commands/pwd.md): gdzie jesteś
- [cat](../commands/cat.md), [less](../commands/less.md): pokazuje tekst; w less `q` kończy
- [cp](../commands/cp.md), [mv](../commands/mv.md), [rm](../commands/rm.md): kopiuje,
  przenosi, usuwa; tutaj nie ma kosza
- [mkdir](../commands/mkdir.md): tworzy folder
- [grep](../commands/grep.md): wiersze, w których jest dane słowo
- [nano](../commands/nano.md): zmienia tekst, od razu tutaj; jest też [vi](../commands/vi.md)
- [man](../commands/man.md): strona o poleceniu: `man cp`

## Mniej pisania

- `Tab` uzupełnia nazwę, a dwa razy pokazuje, co jest możliwe
- `Up` przywołuje poprzednie polecenie, `Ctrl+R` szuka starszego
- `!!` zastępuje ostatnie polecenie: `admin !!` wykonuje je jeszcze raz jako administrator
- `*` zastępuje dowolne litery: `ls *.jpg`
- Pliki można przeciągać z programu Pliki do terminala

Nazwa ze spacją wymaga cudzysłowu: `cat "my letter.txt"`.

## Zatrzymywanie

- `Ctrl+C` kończy działający program
- `Ctrl+Z` wstrzymuje go; `fg` wznawia, `bg` też, ale w tle
- `Ctrl+D` w pustym wierszu kończy pracę

## Łączenie poleceń

To, co pisze jedno polecenie, może czytać następne, gdy stoi między nimi `|`. Pięć
największych plików w folderze:

    du -a Pictures | sort -n -r | head -n 5

A `>` zapisuje to do pliku:

    ls -l > list.txt

To, co było w `list.txt`, wtedy znika; `>>` dopisuje na końcu.

## Własne polecenie

Zapisz te wiersze w pliku, na przykład `hello`:

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

i zrób z niego program:

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md) opisuje krótko cały język.
