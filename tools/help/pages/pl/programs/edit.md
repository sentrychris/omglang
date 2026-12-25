<!-- Translated from English page fcaf536f. -->

# Edytor tekstu

Do listów i notatek oraz do programów.

Nigdy nie pyta, czy zapisać, gdy zamykasz okno: niezapisany tekst jest z powrotem następnym
razem, z kropką przed nazwą, także po awarii. Sam plik zmienia się dopiero wtedy, gdy
zapiszesz go przez `Ctrl+S`.

## Klawisze

- `Ctrl+N`, `Ctrl+O`, `Ctrl+S`: nowy tekst, otwiera tekst, zapisuje go
- `Ctrl+Shift+S`: zapisuje go pod inną nazwą
- `Ctrl+P`: [drukuje](print.md) go, zapisany czy nie
- `Ctrl+W`: zamyka ten tekst; `Ctrl+Page Up`, `Ctrl+Page Down` przechodzą do innych
- `Ctrl+F`, `F3`: szuka i szuka następnego; `Ctrl+H` zamienia
- `Ctrl+G`: przechodzi do wiersza
- `Tab`, `Shift+Tab`: przesuwa zaznaczone wiersze w prawo, w lewo
- `Ctrl+D`: ten wiersz jeszcze raz; `Ctrl+Shift+K` go usuwa
- `Alt+Up`, `Alt+Down`: przesuwa wiersz
- `Ctrl++`, `Ctrl+-`: większe, mniejsze

## Dla programów

- `F5`: uruchamia go; `Ctrl+F5` ze słowami za jego nazwą; `Shift+F5` go zatrzymuje
- `F6`: buduje go
- `F7`: sprawdza go, a `F8` przechodzi do następnego błędu; zapisanie też go sprawdza
- `Ctrl+Shift+I`: porządkuje go
- `Ctrl+/`: zamienia wiersze w komentarze albo z powrotem
- `Ctrl+B`: do drugiego nawiasu

To, czego szukasz, jest wzorcem: `.` to dowolna litera, `[0-9]+` to liczba, a `\.` to
kropka.

## Pliki ze starszych komputerów

Starszy program może zapisywać w innym zestawie znaków niż UTF-8, na przykład Windows-1251.
Edytor sam ustala, w którym, pokazuje go na dole i zapisuje plik w tym samym. Jeśli litery są
błędne, należy wybrać „Znaki” w menu „Plik”, a tam zestaw, w którym są poprawne.
