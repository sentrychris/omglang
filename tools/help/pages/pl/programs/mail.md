<!-- Translated from English page 8109f095. -->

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

Jeśli na to samo konto przychodzą e-maile na inne adresy, wpisz je w polu „Twoje inne adresy” w
ustawieniach konta. Wtedy przy pisaniu można je wybrać w polu „Od”, a odpowiedź wychodzi z adresu, na
który e-mail był napisany. Dostawca musi na to pozwalać.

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

„Szukaj” znajduje nazwiska, adresy i tematy już podczas pisania. `Enter` szuka także w treści e-maili,
najpierw na tym komputerze, a potem na serwerze. W e-mailu muszą być wszystkie słowa. Słowa, które
mają stać obok siebie, ujmuje się w cudzysłów: `"cup of tea"`.

E-maile, które były otwarte, i te z ostatnich 30 dni są na tym komputerze i można je czytać bez sieci. To, co
zrobisz z nimi w tym czasie, stanie się później także na serwerze.

## Sortowanie nowych e-maili

„Reguły dla nowych e-maili…” w menu „Plik” wkłada nowe e-maile do folderów, oznacza je jako
przeczytane albo daje im gwiazdkę. Reguła podaje słowa z nadawcy, odbiorcy albo tematu, a liczy się
pierwsza pasująca. „Sortuj e-maile takie jak ten…” w menu „E-mail” zaczyna regułę od nadawcy
pokazanego e-maila.

Reguły działają, gdy program pocztowy jest uruchomiony. E-mail, który wróci do folderu Odebrane z
twojej ręki, już tam zostaje.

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

## E-maile podpisane i zaszyfrowane

Podpisany e-mail pokazuje, od kogo jest i że nikt go nie zmienił. Zaszyfrowany mogą przeczytać tylko
odbiorcy; każdy inny może przeczytać każdy, kto prowadzi jakiś serwer po drodze. Do obu rzeczy
potrzebny jest klucz: „Twoje klucze…” w menu „Plik”, pod twoim adresem, tworzy go albo bierze z pliku.
Może to być certyfikat z twojej firmy (S/MIME) albo klucz z innego programu (OpenPGP).

- „Podpisz”, gdy piszesz e-mail: twój klucz idzie razem z nim, żeby inni mogli odpisać w sposób
  zaszyfrowany
- „Zaszyfruj”: potrzebne są klucze wszystkich odbiorców. Klucz przychodzi z e-mailem, który ktoś
  podpisał, albo z pliku, przez „Klucze innych osób…” w menu „Plik”
- Nad podpisanym e-mailem jest napisane, kto go podpisał albo co jest nie tak. „Szczegóły…” mówi
  więcej
- Każdy może utworzyć klucz z dowolną nazwą. Aby mieć pewność, zapytaj właściciela o numer, na
  przykład przez telefon, i porównaj go: „Porównaj numer…”
- „Zapisz kopię…”, przy twoich kluczach: bez twojego klucza nikt nie przeczyta e-maili zaszyfrowanych
  dla ciebie, ty też nie

Inni nadal mogą zobaczyć, kto do kogo pisze i kiedy. „Szukaj” nie znajduje tego, co jest w
zaszyfrowanych e-mailach.

## Czego nie widać

- Obrazy, których nie ma w samym e-mailu, nigdy nie są pobierane: nadawca zobaczyłby, kiedy i gdzie go
  czytasz
- Nic, co jest w e-mailu, nie jest uruchamiane, a to, co jest zaprojektowane jak strona, rysuje proces, który nie może
  zrobić nic innego
- Link mówi, dokąd prowadzi, i pyta, zanim otworzy przeglądarkę. Nazwa w tekście może być inna niż nazwa
  strony: czytaj tę w pytaniu
- Plik, który mógłby być programem, nie otworzy się stąd. Możesz go zapisać, jeśli wiesz, kto go przysłał i
  dlaczego
- Zaszyfrowany e-mail, który po drodze został zmieniony, nie jest pokazywany, podobnie jak e-mail dla
  klucza, którego nie masz. Zamiast niego jest o tym informacja

## Czy to bezpieczne?

To, co idzie do twoich serwerów, jest zaszyfrowane, a serwer musi pokazać, kim jest. Jeśli nie może, program pyta.
Przejdź dalej tylko wtedy, gdy to twój własny serwer albo gdy osoba, która go prowadzi, podała ci te same
liczby.

Ale ten program i jego szyfrowanie powstały jako część OMG i nikt spoza projektu ich nie sprawdził. Nie używaj go do
tego, co musi pozostać tajne za wszelką cenę.

W terminalu jest polecenie [mail](../commands/mail.md).
