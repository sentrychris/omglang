<!-- Translated from English page 93abe6ba. -->

# E-mail

Czyta i pisze e-maile na koncie, które masz u dostawcy albo na własnym serwerze.

## Twoje konto

Za pierwszym razem program pyta o imię i nazwisko, adres i hasło, i szuka serwerów, które należą do tego
adresu. Pokazuje ich nazwy, zanim wyśle tam hasło. Jeśli ich nie znajdzie, dostawca podaje na swoich
stronach pomocy, jak się nazywają: szukaj „IMAP” i „SMTP”.

- Wielu dostawców chce hasła zrobionego tylko dla programu pocztowego, „hasła do aplikacji”. Tworzysz je na
  ich stronie, tam, gdzie zmieniasz swoje hasło. Tak robią Google, Apple, Yahoo i Fastmail
- Outlook.com i Hotmail nie wpuszczają już nikogo z hasłem, a Proton Mail tylko z własnym programem. Tutaj
  nie działają
- „Zachowaj hasło”: jest przechowywane w postaci zaszyfrowanej i otwiera się, gdy logujesz się swoim hasłem.
  Bez tego program pyta za każdym razem

W menu „Plik” są ustawienia każdego konta oraz „Inne konto…”.

## Czytanie

Po lewej są foldery z liczbą e-maili, których jeszcze nie przeczytano. Wybrany e-mail widać pod listą, a po
sekundzie liczy się jako przeczytany.

- `Up`, `Down`: inny e-mail; `Enter` otwiera go w osobnym oknie
- `Ctrl+J`: następny nieprzeczytany
- `Ctrl+M`: oznacza go jako nieprzeczytany albo jako przeczytany
- `Ctrl+D`: daje mu gwiazdkę albo ją zabiera
- `Ctrl+E`: do archiwum, jeśli dostawca je ma
- `Delete`: do kosza. Co zostanie usunięte tam, znika na zawsze
- `Shift` albo `Ctrl` z kliknięciem wybiera kilka. Można je przeciągnąć do folderu
- `F5`: sprawdza, czy są nowe e-maile. Przychodzą też same

„Szukaj” znajduje nazwiska, adresy i tematy już podczas pisania. Po `Enter` serwer zagląda także do treści
e-maili.

E-maile, które były otwarte, i te z ostatnich 30 dni są na tym komputerze i można je czytać bez sieci. To, co
zrobisz z nimi w tym czasie, stanie się później także na serwerze.

## Zaproszenia

E-mail z zaproszeniem pokazuje, na co, kiedy i gdzie, i pyta „Tak”, „Może” czy „Nie”. Odpowiedź trafia do osoby,
która zaprasza, a przy „tak” i „może” wydarzenie jest w twoim kalendarzu. Odpowiedź można później zmienić w tym
samym e-mailu. Dopóki nie naciśniesz przycisku, nic nie zostaje zapisane i nikt się nie dowie, że e-mail
został przeczytany.

Gdy coś zostaje odwołane albo ktoś odpowiada na twoje zaproszenie, jeden przycisk uaktualnia kalendarz. Jeśli
e-mail przychodzi od kogoś innego niż zaproszenie, jest to napisane nad przyciskami.

## Pisanie

`Ctrl+N` zaczyna e-mail, `Ctrl+R` odpowiada na ten, który widać, `Ctrl+Shift+R` odpowiada wszystkim, którzy go
dostali, a `Ctrl+L` przekazuje go dalej. Gdy wpisujesz nazwisko, program podpowiada osoby z kontaktów oraz te, od
których przyszły e-maile albo do których wysłano e-maile: `Down` i `Enter` wybierają jedną z nich. „Dodaj nadawcę
do kontaktów” w menu „E-mail” zapamiętuje kogoś.

- `Ctrl+Enter`: wysyła. Bez sieci e-mail czeka i wychodzi, gdy tylko sieć się pojawi
- `Ctrl+S`: odkłada go do szkiców. Otwórz go tam, żeby pisać dalej
- „Dołącz plik…”: pliki można też przeciągnąć do okna
- „Kopie…”: inni, którzy też go dostaną. Nazwisk z pola „Ukryta kopia do” nikt nie widzi

To, co piszesz, jest zapisywane w trakcie pisania. Jeśli komputer się wyłączy, okno będzie znowu na miejscu, gdy
następnym razem otworzysz program.

E-mail, którego serwer nie przyjmie, zostaje w „Czeka na wysłanie” razem z powodem. Otwórz go, żeby go zmienić, i
wyślij jeszcze raz.

## Czego nie widać

- Obrazy, których nie ma w samym e-mailu, nigdy nie są pobierane: nadawca zobaczyłby, kiedy i gdzie go
  czytasz
- Nic, co jest w e-mailu, nie jest uruchamiane, a to, co jest zaprojektowane jak strona, rysuje proces, który nie może
  zrobić nic innego
- Link mówi, dokąd prowadzi, i pyta, zanim otworzy przeglądarkę. Nazwa w tekście może być inna niż nazwa
  strony: czytaj tę w pytaniu
- Plik, który mógłby być programem, nie otworzy się stąd. Możesz go zapisać, jeśli wiesz, kto go przysłał i
  dlaczego
- Zaszyfrowanych e-maili (PGP, S/MIME) nie da się przeczytać, a podpisy nie są sprawdzane

## Czy to bezpieczne?

To, co idzie do twoich serwerów, jest zaszyfrowane, a serwer musi pokazać, kim jest. Jeśli nie może, program pyta.
Przejdź dalej tylko wtedy, gdy to twój własny serwer albo gdy osoba, która go prowadzi, podała ci te same
liczby.

Ale ten program i jego szyfrowanie powstały jako część OMG i nikt spoza projektu ich nie sprawdził. Nie używaj go do
tego, co musi pozostać tajne za wszelką cenę.

W terminalu jest polecenie [mail](../commands/mail.md).
