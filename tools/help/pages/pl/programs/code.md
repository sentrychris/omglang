<!-- Translated from English page ab752edb. -->

# OMG Code

Do programów w OMG i projektów, do których należą: pokazuje błędy już podczas pisania, buduje
i uruchamia programy oraz przechodzi przez nie wiersz po wierszu.

„Otwórz folder…” w menu „Plik” otwiera projekt, „Nowy projekt…” go tworzy. Pliki są po lewej.
Tak jak w [edytorze tekstu](edit.md), niezapisany tekst jest
z powrotem następnym razem.

## Podczas pisania

- `Ctrl+Space`: nazwy, które tu pasują; `Enter` wstawia jedną z nich, a pojawiają się też same
- `Ctrl+I`: czym jest nazwa przy kursorze; to samo widać, gdy zatrzymasz na niej wskaźnik
- `F8`, `Shift+F8`: następny błąd, poprzedni; `Alt+Enter` proponuje poprawkę
- `Ctrl+Shift+I`: porządkuje wiersze

Czerwona linia pod słowem to błąd, żółta to coś, czemu warto się przyjrzeć.

## Jak się poruszać

- `F12`: gdzie nazwa jest zadeklarowana, tak samo działa kliknięcie z `Ctrl`; `Alt+Left` wraca
- `Shift+F12`: wszystkie miejsca, w których jest używana
- `F2`: zmienia ją we wszystkich plikach naraz
- `Ctrl+P`: plik, po kilku literach jego nazwy
- `Ctrl+Shift+O`, `Ctrl+T`: nazwa w tym pliku, w całym projekcie
- `Ctrl+Shift+F`, `Ctrl+Shift+H`: znajduje tekst we wszystkich plikach, zamienia go tam

## Uruchamianie

- `F5`: uruchamia program w debuggerze; `Ctrl+F5` bez niego
- `F7`: buduje go jako plik, który działa sam
- `Shift+F5`: kończy go
- `Ctrl+Shift+U`, `Ctrl+Shift+M`: co wypisał, wszystkie problemy

„Terminal” w menu „Widok” otwiera powłokę w folderze projektu. U góry wybierasz, który program
uruchamiać: ten, na który patrzysz, czy zawsze ten sam. „Argumenty…” w menu „Program” to słowa
za jego nazwą.

## W debuggerze

- `F9`: punkt przerwania w tym wierszu; program zatrzyma się przed nim. Kliknięcie obok numeru
  wiersza robi to samo
- `F5`: kontynuuje
- `F10`, `F11`, `Shift+F11`: do następnego wiersza, do wnętrza wywołania, z procedury
- `F6`: wstrzymuje program tam, gdzie właśnie jest

Gdy program stoi, z boku widać jego zmienne i to, kto kogo wywołał, a wskaźnik zatrzymany na
nazwie pokazuje jej wartość. `F2` lub dwukrotne kliknięcie zmiennej ją zmienia. „Warunek…”
w menu punktu przerwania sprawia, że program zatrzymuje się tylko czasem, na przykład przy
`n > 100`. Zatrzymuje się też na błędzie, którego nic nie obsługuje, zanim się zakończy.
[`omg-debug`](../commands/omg-debug.md) robi to samo w terminalu.

## Z git

Kolory obok tekstu pokazują, które wiersze są nowe lub zmienione od ostatniego commita.
`Ctrl+Shift+G` pokazuje zmienione pliki; zaznacz te, które należą do siebie, napisz, co
zostało zrobione, i utwórz commit klawiszami `Ctrl+K` i `Ctrl+Enter`. W menu „Git” są gałęzie
i historia, stamtąd też wysyła się commity innym. Więcej jest na stronie polecenia
[git](../commands/git.md).
