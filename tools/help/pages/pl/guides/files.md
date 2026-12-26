<!-- Translated from English page 204f2ce8. -->

# Pliki i foldery

To, co tworzysz, jest w twoim katalogu domowym, a pokazuje go program Pliki.

Każdy ma swój: `/home/ada` należy do Ady i nikt inny nie może do niego zajrzeć. W terminalu oznacza go `~`. Są tam też
nowe teksty, obrazy ekranu i to, co rozpakujesz.

- **Znaleźć coś**: `Ctrl+F` w programie [Pliki](../programs/files.md) szuka nazw w otwartym folderze i we wszystkich pod
  nim. „Szukaj też w plikach” w menu Widok szuka tekstów według tego, co w nich jest.
- **Odzyskać coś**: to, co wyrzucasz, leży w koszu, po lewej w programie Pliki, dopóki go nie opróżnisz. Wyciągnij to
  stamtąd albo prawym przyciskiem wybierz „Odłóż na miejsce”. `Ctrl+Z` cofa ostatnią rzecz.
- **Wybrać inny program** dla rodzaju plików: prawy przycisk, „Otwórz za pomocą”, „Inny program” i „Zawsze używaj do takich
  plików”.
- **Rozpakować archiwum** (`.zip`, `.tar.gz` i inne): dwa kliknięcia albo „Rozpakuj tutaj”. „Kompresuj” tworzy archiwum.
- **Zrobić miejsce**: [Miejsce na dysku](../programs/space.md) pokazuje, co zajmuje go najwięcej. To, co jest w koszu,
  zajmuje miejsce, dopóki kosz nie zostanie opróżniony.

## Pendrive’y

Pendrive pojawia się chwilę po włożeniu: Pliki pokazują go po lewej, a jego pliki są w
`/media`. Zanim go wyjmiesz, kliknij tam jego nazwę prawym przyciskiem i wybierz „Wysuń”:
komunikat powie, kiedy wszystko jest zapisane.

Pendrive’y i karty pamięci mają FAT32 lub exFAT, które system czyta i zapisuje. Pliki z Windows
(NTFS) i Linuksa (ext4, btrfs) można tylko czytać. Jeśli pendrive jest zaszyfrowany, pulpit
pyta o jego hasło.

[Pendrive’y](../programs/sticks.md) to program, który wymazuje pendrive i go szyfruje.

## Kopie zapasowe

Dysk może się zepsuć, a komputer mogą ukraść. [Kopie zapasowe](../programs/backup.md) to
program, który przechowuje starsze wersje twoich plików na pendrivie, także sam po każdym jego
włożeniu, i odzyskuje pojedyncze pliki.

## Pliki ukryte

Nazwy zaczynające się kropką są pomijane. Programy trzymają w nich swoje ustawienia, większość w `~/.config`. `Ctrl+H` je
pokazuje.

## W terminalu

[ls](../commands/ls.md) pokazuje, co jest w folderze, [cp](../commands/cp.md) kopiuje, [mv](../commands/mv.md) przenosi i
zmienia nazwy, [find](../commands/find.md) szuka plików, a [grep](../commands/grep.md) słów w nich.
[rm](../commands/rm.md) usuwa od razu: nie zna kosza.
