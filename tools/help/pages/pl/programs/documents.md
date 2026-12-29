<!-- Translated from English page 7dcbaa66. -->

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
- `Ctrl+S`: zapisuje to, co zostało wypełnione; `Ctrl+Shift+S` zapisuje kopię

Każdy dokument otwiera się na stronie, na której się go zostawiło. Gdy zmieni się jego plik, okno pokazuje nowy.

Zablokowany dokument pyta o swoje hasło. Okno go nie przechowuje.

## Formularze

Tam, gdzie można coś wpisać, strona jest jasnoniebieska. Kliknij tam albo przechodź od pola do pola klawiszem
`Tab`. `Space` zaznacza pole wyboru, `Enter` kończy wiersz. `Ctrl+Z` cofa to, co zrobiono ostatnio.

Dopóki nie zapiszesz, nic nie trafia do pliku. Okno pyta, zanim się zamknie z czymś, co nie jest zapisane.
Formularz można też wydrukować bez zapisywania.

Sumy nie są obliczane: wpisz je samodzielnie. Przycisk, który wysyła formularz przez internet, nic tu nie robi.
Zapisz formularz i wyślij plik.

Jeśli ktoś podpisał dokument, okno pyta przed pierwszą zmianą, bo po niej podpis może przestać być ważny.
Niektórzy autorzy nie pozwalają wypełniać swoich formularzy; okno to mówi.

## Bezpieczne otwieranie

Dokument może pochodzić od kogokolwiek. Nic w nim nigdy nie jest uruchamiane, a taki, który jest uszkodzony albo
zrobiony po to, żeby zaszkodzić, nie pociągnie za sobą okna. Odnośnik do sieci otwiera się dopiero po pytaniu, które
pokazuje jego adres.

## Czego jeszcze nie potrafi

Nie zapisuje notatek i nie potrafi podpisywać.

W terminalu [pdftotext](../commands/pdftotext.md) wypisuje tekst dokumentu, [pdfinfo](../commands/pdfinfo.md) mówi, co
o nim wiadomo, a [pdftoppm](../commands/pdftoppm.md) robi obrazy z jego stron.
