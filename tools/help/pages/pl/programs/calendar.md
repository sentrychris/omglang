<!-- Translated from English page c779f794. -->

# Kalendarz

Pokazuje, co i kiedy się dzieje: spotkania, urodziny, święta i zaproszenia, według miesiąca,
tygodnia, dnia albo jako listę, a także to, co jest do zrobienia.

- Dwa kliknięcia dnia albo godziny pozwalają coś tam zapisać. Przeciągnij przez kilka dni lub
  godzin, jeśli coś trwa dłużej
- Przeciągnij wydarzenie na inny dzień lub inną godzinę albo przeciągnij jego krawędź, aby je
  wydłużyć lub skrócić
- Dwa kliknięcia wydarzenia otwierają je. „Powtarzanie” jest dla tego, co dzieje się wciąż na nowo,
  a „Przypomnienie” to wiadomość przed początkiem, także gdy to okno jest zamknięte
- Gdy coś się powtarza, program pyta, czy chodzi o „Tylko to”, „To i wszystkie późniejsze” czy
  „Cała seria”
- `Ctrl+Z` cofa to, co zrobiono ostatnio, także usunięcie

Po lewej są twoje kalendarze. Kliknięcie pola przed kalendarzem ukrywa go. Pod prawym przyciskiem
myszy są jego nazwa, kolor i „Zapisz jako plik…”. Urodziny pochodzą z twoich
[kontaktów](contacts.md). Pod prawym przyciskiem myszy są tam „Przypomnienia o urodzinach…”, czyli
wiadomość tego samego dnia lub kilka dni wcześniej.

Godziny są według twojego zegara. Dla wydarzenia w innym kraju wybierz jego strefę czasową:
zostanie pokazane o godzinie, która jest wtedy tutaj, także wtedy, gdy czas zmienia się tylko
w jednym z tych krajów.

## Zadania

Zadanie to coś do zrobienia, z dniem, do którego trzeba to zrobić, albo bez niego. „Zadania”, obok
miesiąca i tygodnia, pokazują je wszystkie. Aby dodać nowe, wpisz je w pole u góry i naciśnij
`Enter`. Kliknięcie pola przy zadaniu odhacza je. Zadanie, które się powtarza, wraca na następny
raz.

- Dwa kliknięcia zadania otwierają je, aby zmienić jego dzień, priorytet, przypomnienie i notatki
- Zadania z dniem są też w widoku miesiąca, tygodnia i dnia. Przeciągnij je na inny dzień
- „Także ukończone” pokazuje też te, które odhaczono

## Klawisze

- `Ctrl+N`: nowe wydarzenie
- `Ctrl+Shift+N`: nowe zadanie
- `Space`: odhacza zadanie na liście zadań
- `Up`, `Down`, `Left`, `Right`: do innego dnia lub innej godziny. Z `Shift` wybiera się kilka
- `Enter`: otwiera wydarzenie albo pozwala zapisać coś w tym miejscu
- `Alt+Up`, `Alt+Down`: do poprzedniego lub następnego wydarzenia
- `Page Up`, `Page Down`: poprzedni lub następny miesiąc, tydzień lub dzień
- `Alt+1` do `Alt+5`: dzień, tydzień, miesiąc, lista i zadania
- `Ctrl+T`: dzisiaj
- `Ctrl+G`: dowolny inny dzień
- `Ctrl+F`: szukanie
- `Ctrl+P`: drukowanie

## To samo w telefonie

„Konta…” dodaje serwer, na którym twój telefon trzyma swoje kalendarze, według adresu e-mail albo
nazwy serwera. Od tej chwili to, co zmienisz tutaj, trafia tam od razu, a to, co zmieni się tam,
przychodzi w ciągu kwadransa. Bez połączenia możesz pracować dalej, a zmiany zostaną wysłane
później. Działa to z serwerami CalDAV, takimi jak Nextcloud, Radicale i serwery wielu dostawców
poczty. Niektórzy z nich chcą hasła, które tworzy się na ich stronach tylko dla jednego programu.

Google pozwala takim programom tylko czytać, pod tajnym adresem, który widać w ustawieniach jego
kalendarza. Tak samo jest u Microsoftu z kalendarzem, który tam opublikowano. Taki adres przyjmuje
„Subskrybuj kalendarz…”. Nadaje się to też do świąt, meczów i planów zajęć.

## Zaproszenia

„Goście” to ci, którzy mają przyjść. Przy zapisywaniu program pyta, czy mają dostać e-mail. Ich
odpowiedź wraca jako e-mail, a [E-mail](mail.md) wpisuje ją do kalendarza. Tak samo robi
z zaproszeniami, które przysyłają ci inni. Możesz na nie odpowiedzieć tam albo tutaj.

„Znajdź wolny termin…”, pod listą gości, pokazuje dzień z wierszem dla każdego gościa i to, kiedy
ma on zajęty czas, a „Następny wolny termin” znajduje najbliższy termin, który pasuje wszystkim.
`Left` i `Right` przesuwają o pół godziny, a `Up` i `Down` o dzień. Działa to, gdy twoje konto jest
na serwerze, na którym są też kalendarze twoich gości, na przykład w firmie lub w rodzinie. Serwer
mówi, kiedy goście mają zajęty czas, ale nie mówi czym. O wszystkich innych nic nie wiadomo.

## Drukowanie

`Ctrl+P` drukuje miesiąc, tygodnie, dni z ich godzinami, listę albo twoje zadania, od jednego dnia
do drugiego. „Zapisz jako PDF…” tworzy zamiast tego plik.

## Pliki

„Importuj z pliku…” czyta pliki `.ics`, które potrafi zapisać prawie każdy kalendarz. Można je też
upuścić na okno. W terminalu z tymi samymi kalendarzami pracuje
[omg-agenda](../commands/omg-agenda.md).
