<!-- Translated from English page 8c1bbcd8. -->

# Dokumenty

Pokazuje pliki PDF: książki, formularze, slajdy, wszystko, co ma wszędzie wyglądać tak samo.

- `Page Down`, `Page Up` albo kółko: dalej, z powrotem; `Ctrl+Page Down` o całą stronę
- `Ctrl+Home`, `Ctrl+End`: pierwsza strona, ostatnia
- `Ctrl+G`: do strony o podanym numerze
- `Ctrl++`, `Ctrl+-` albo kółko z `Ctrl`: większe, mniejsze
- `Ctrl+1`: cała strona; `Ctrl+2`: tak szeroka jak okno; `Ctrl+0`: jak na papierze
- `Ctrl+R`: obraca strony. Plik zostaje taki, jaki jest
- `F9`: spis treści i małe obrazy wszystkich stron, z boku
- `Ctrl+F`: znajduje słowa; `F3` następne miejsce, `Shift+F3` poprzednie
- `Ctrl+C`: kopiuje słowa zaznaczone myszą
- `Alt+Left`: z powrotem tam, gdzie się było przed przejściem za odnośnikiem
- `F5`: prezentacja, strona po stronie na całym ekranie; `Escape` ją kończy
- `Ctrl+P`: drukuje dokument, zobacz [Drukowanie](print.md)
- `Ctrl+H`, `Ctrl+U`, `Ctrl+K`: wyróżnia zaznaczone słowa, podkreśla je, przekreśla je
- `Ctrl+S`: zapisuje to, co zostało wypełnione lub napisane; `Ctrl+Shift+S` zapisuje kopię

Każdy dokument otwiera się na stronie, na której się go zostawiło. Gdy zmieni się jego plik, okno pokazuje nowy.

Zablokowany dokument pyta o swoje hasło. Okno go nie przechowuje.

## Formularze

Tam, gdzie można coś wpisać, strona jest jasnoniebieska. Kliknij tam albo przechodź od pola do pola klawiszem
`Tab`. `Space` zaznacza pole wyboru, `Enter` kończy wiersz. `Ctrl+Z` cofa to, co zrobiono ostatnio.

Dopóki nie zapiszesz, nic nie trafia do pliku. Okno pyta, zanim się zamknie z czymś, co nie jest zapisane.
Formularz można też wydrukować bez zapisywania.

Liczby i daty wyglądają tak, jak chce autor. Wpisuj je, jak chcesz: okno mówi, co jest nie tak, gdy nie może
którejś odczytać. Zwykłe sumy są obliczane podczas pisania. Gdy formularz ma inne, okno mówi, że trzeba je
wypełnić samodzielnie.

Przycisk, który wysyła formularz przez internet, nic tu nie robi. Zapisz formularz i wyślij plik.

Jeśli ktoś podpisał dokument, okno pyta przed pierwszą zmianą, bo po niej podpis może przestać być ważny.
Niektórzy autorzy nie pozwalają wypełniać swoich formularzy; okno to mówi.

## Notatki

Zaznacz słowa myszą i naciśnij `Ctrl+H`. Przycisk z piórem ma więcej: kartkę z notatką, słowa pisane na
stronie i rysowanie. Zmienia też kolory. Kliknij notatkę, żeby ją wybrać, i naciśnij `Enter`, żeby ją
przeczytać, albo `Delete`, żeby ją usunąć.

Lista wszystkich notatek jest z boku. Zostają w dokumencie, gdy się go zapisze, więc inni też je widzą.

## Podpisywanie

„Podpisz…” w menu „Plik” wstawia Twój podpis do dokumentu. Kliknij miejsce, w którym ma być, albo naciśnij
`Enter`. Za pierwszym razem tworzy się podpis: nazwa i hasło. Jeśli urząd certyfikacji dał Ci podpis w pliku
(`.p12` albo `.pfx`), użyj tego. Zachowaj jego kopię i hasło: nikt nie może Ci ich zwrócić.

Gdy ktoś podpisał dokument, wiersz nad stroną mówi, kto to był i czy podpis jest poprawny. Pod „Podpisy…”
widać, kiedy dokument podpisano, co potem zmieniono, i dokument taki, jaki był wtedy.

Każdy może wpisać do podpisu dowolne nazwisko. Każdy podpis ma numer: zapytaj o niego tę osobę, na przykład
przez telefon, i porównaj oba. Potem potwierdź, że znasz ten podpis. Nie sprawdza się, czy ktoś wycofał swój.

## Bezpieczne otwieranie

Dokument może pochodzić od kogokolwiek. Nic w nim nigdy nie jest uruchamiane, a taki, który jest uszkodzony albo
zrobiony po to, żeby zaszkodzić, nie pociągnie za sobą okna. Odnośnik do sieci otwiera się dopiero po pytaniu, które
pokazuje jego adres.

## Czego jeszcze nie potrafi

Nie zmienia tego, co jest na stronach, ani tego, jakie są strony. Kluczami na kartach nie można podpisywać.

W terminalu [pdftotext](../commands/pdftotext.md) wypisuje tekst dokumentu, [pdfinfo](../commands/pdfinfo.md) mówi, co
o nim wiadomo, a [pdftoppm](../commands/pdftoppm.md) robi obrazy z jego stron.
