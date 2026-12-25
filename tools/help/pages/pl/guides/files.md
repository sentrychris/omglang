<!-- Translated from English page ca6f91c3. -->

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

Pendrive pojawia się chwilę po włożeniu: Pliki pokazują go po lewej, a jego pliki są w `/media`. Zanim go wyjmiesz, poczekaj,
aż wszystko się skopiuje, i jeszcze kilka sekund: wtedy wszystko jest na pendrivie.

Pendrive’y i karty pamięci do 32 GB mają zwykle FAT32, który system czyta i zapisuje.

## Pliki ukryte

Nazwy zaczynające się kropką są pomijane. Programy trzymają w nich swoje ustawienia, większość w `~/.config`. `Ctrl+H` je
pokazuje.

## W terminalu

[ls](../commands/ls.md) pokazuje, co jest w folderze, [cp](../commands/cp.md) kopiuje, [mv](../commands/mv.md) przenosi i
zmienia nazwy, [find](../commands/find.md) szuka plików, a [grep](../commands/grep.md) słów w nich.
[rm](../commands/rm.md) usuwa od razu: nie zna kosza.
