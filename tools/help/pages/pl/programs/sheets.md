<!-- Translated from English page b4959e02. -->

# Arkusz kalkulacyjny

Do tabel, które same liczą: budżet, oceny, godziny pracy, koszt podróży.

Otwiera i zapisuje pliki Microsoft Excel od 2007 roku (`.xlsx`) i LibreOffice (`.ods`), a także tabele jako
zwykły tekst (`.csv`). „Zapisz jako PDF…” w menu „Plik” tworzy strony, które na każdym komputerze wyglądają
tak samo.

## Formuły

To, co zaczyna się od `=`, jest formułą. Formuła pokazuje swój wynik i oblicza go ponownie, gdy zmieni się
komórka, której używa.

- `=B2*C2`: to, co jest w `B2`, razy to, co jest w `C2`
- `=SUM(B2:B9)`: suma wszystkich liczb od `B2` do `B9`. `Alt+=` wpisuje to za ciebie
- `=IF(D2>100, "much", "little")`: jedno z dwojga
- `=Prices!B2`: komórka arkusza „Prices”

Nazw komórek nie trzeba wpisywać: klikaj komórki podczas pisania formuły albo przeciągnij myszą po kilku. Gdy
wpisujesz pierwsze litery funkcji, lista pokazuje te, które pasują. „Funkcja…” w menu „Wstaw” ma je wszystkie i
pozwala szukać ich według tego, co robią. W każdym języku mają angielskie nazwy.

Tam, gdzie półtora pisze się `1,5`, między częściami funkcji stoi `;`: `=ROUND(B2; 2)`.

Formuła skopiowana w inne miejsce używa tam innych komórek: wiersz niżej bierze te, które są wiersz niżej. `$`
ją przed tym powstrzymuje: `$B$1` to wszędzie `B1`. Wstawia go `F4`.

Co mówi komórka, gdy nie można jej obliczyć:

- `#DIV/0!`: coś jest dzielone przez zero
- `#NAME?`: nie ma takiej funkcji ani takiej nazwy
- `#REF!`: komórka, o którą chodzi, została usunięta
- `#VALUE!`: tam, gdzie potrzebna jest liczba, stoi tekst
- `#N/A`: nie ma tego, czego się szuka
- `#SPILL!`: wynik potrzebuje kilku komórek, a jedna z nich nie jest pusta

## Klawisze

- `Enter`, `Tab`: zapisuje wpis i przechodzi dalej, w dół albo w bok; z `Shift` w drugą stronę
- `F2`: zmienia to, co jest w komórce; `Escape` zostawia wszystko tak, jak było
- `Alt+Enter`: nowy wiersz w komórce
- `Ctrl+Enter`: wpisuje to samo do wszystkich zaznaczonych komórek
- `Ctrl` ze strzałką: na koniec tabeli; z `Shift` zaznacza wszystko aż do tego miejsca
- `Ctrl+Space`, `Shift+Space`: cała kolumna, cały wiersz; `Ctrl+A` tabela
- `Ctrl+D`, `Ctrl+R`: kopiuje pierwszą komórkę w dół albo w bok
- `Ctrl+Shift+V`: wkleja tylko wartości
- `Ctrl+Z`, `Ctrl+Y`: cofa to, co zrobiono ostatnio, i robi to znowu
- `Ctrl+F`, `F3`: szuka, i szuka następnego; `Ctrl+H` zamienia
- `Ctrl+G`: przechodzi do komórki, na przykład `C200`
- `Ctrl+Page Down`, `Ctrl+Page Up`: następny arkusz, poprzedni
- `Ctrl+1`: wszystko o wyglądzie komórek
- `Ctrl+B`, `Ctrl+I`, `Ctrl+U`: pogrubienie, kursywa, podkreślenie
- `Ctrl++`, `Ctrl+-`: dodaje komórki, usuwa komórki
- `Ctrl+;`: dzisiejsza data
- `F6`: od tabeli do narzędzi, paska formuły i arkuszy, i z powrotem

## Myszą

Przeciągnij po komórkach, aby je zaznaczyć. Ich sumę widać na dole okna. Przeciągnij mały kwadrat w rogu
zaznaczonych komórek, aby je kontynuować: po `1` i `2` idą 3, 4, 5, formuła się kopiuje, a data idzie dzień po
dniu. Przeciągnij krawędź zaznaczenia, aby je przenieść.

Przeciągnij linię między dwiema literami u góry, aby poszerzyć kolumnę. Dwa kliknięcia w tym miejscu nadają jej
taką szerokość, jakiej potrzebuje.

## Sortowanie i filtry

Menu „Dane” sortuje tabelę według kolumny, w której jesteś, a z „Sortuj…” nawet według trzech. „Filtr” umieszcza
na każdej kolumnie przycisk. Jego lista mówi, które wiersze są pokazane, a pozostałe są tylko ukryte: „Pokaż
wszystkie wiersze” przywraca je. W pierwszym wierszu tę listę otwiera `Alt+Down`. W innych komórkach
podsuwa ona teksty, które już są w kolumnie.

„Zablokuj wiersze i kolumny” w menu „Widok” zatrzymuje na miejscu to, co jest nad komórką, w której jesteś, i
obok niej, żeby nazwy kolumn było widać także wtedy, gdy idziesz w dół.

## Formatowanie warunkowe

Kolor komórki może zależeć od tego, co w niej jest: czerwony dla wszystkiego poniżej zera albo
zielony dla dziesięciu największych wartości. Zaznacz komórki, a potem w menu „Format” wybierz
„Formatowanie warunkowe” i „Nowy…”. Tam określasz, kiedy formatowanie obowiązuje i jak wyglądają
wtedy komórki. Gdy zmienia się wartość, zmienia się też jej kolor. W tym samym menu są jeszcze:

- „Kolory od najmniejszej do największej wartości”: małe wartości mają jeden kolor, duże inny, a
  pozostałe któryś pomiędzy nimi
- „Paski zależne od wartości”: w każdej komórce pasek, tym dłuższy, im większa wartość
- „Małe obrazy”: strzałka, światło lub flaga pokazuje, jak duża jest wartość

Dzięki formule kolor może zależeć od innej komórki. Dla komórek od `A2` do `D9` formuła `=$C2>100`
koloruje cały wiersz, gdy wartość w jego kolumnie `C` jest większa niż 100. To formuła dla pierwszej
komórki, a pozostałe używają komórek obok siebie, tak jak przy kopiowaniu.

„Wszystko w tym arkuszu…” pokazuje listę wszystkich formatowań, żeby można było je zmienić albo
usunąć. Gdy dla komórki obowiązują dwa, pierwszeństwo ma to, które stoi wyżej; „Przenieś w górę” i
„Przenieś w dół” zmieniają ich kolejność.

## Drukowanie

„Strona…” w menu „Plik” ma papier, to, co stoi u góry i u dołu każdej strony, oraz wiersze, które wracają na
każdej stronie. „Według liczby stron” zmniejsza tam szeroką tabelę tak, żeby zmieściła się na jednej. Arkusz
można też [drukować](print.md) po kawałku: najpierw zaznacz komórki, a potem wybierz „Tylko zaznaczone komórki”.

## Pliki innych programów

Inne programy umieją rzeczy, których ten nie umie, na przykład wykresy. Gdy plik ma coś z tego, wymienia to
wiersz nad tabelą. To nadal jest w pliku, dopóki go nie zapiszesz.

Gdyby coś miało zginąć, okno mówi o tym przed zapisaniem. Zapisz wtedy arkusz kalkulacyjny pod inną nazwą, a
pierwszy plik zostanie taki, jaki jest. Plik `.csv` zachowuje tylko jeden arkusz i tylko to, co pokazują
komórki, bez formuł i bez kolorów.

Gdy plik `.csv` wygląda źle, wybierz „Jak zapisany jest plik…” w menu „Plik”. Tam podajesz, co stoi między
kolumnami i jakich znaków używa plik.

## Bezpieczny do otwarcia

Arkusz kalkulacyjny może pochodzić od kogokolwiek. Makra w nim nigdy nie są uruchamiane, formuła nie może
uruchamiać programów ani pobierać niczego z internetu, a formuła w pliku `.csv` pozostaje tekstem. Odnośnik
otwiera się dopiero po pytaniu, które pokazuje jego adres.

## Po awarii

To, czego nie zapisano, jest zachowywane co kilka sekund. Jeśli program albo komputer się zatrzyma, arkusz
kalkulacyjny będzie tu znowu przy następnym otwarciu programu. Zapisz go wtedy, jeśli chcesz go zachować.

## Czego jeszcze nie umie

Nie rysuje wykresów, nie pokazuje obrazów i nie ma tabel przestawnych. Nie zna reguł określających, co można
wpisać. Arkuszy kalkulacyjnych sprzed 2007 roku (`.xls`) ani arkuszy z hasłem nie można otworzyć.
