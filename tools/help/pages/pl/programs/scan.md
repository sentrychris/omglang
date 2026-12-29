<!-- Translated from English page 72336665. -->

# Skanowanie

Skanuje strony skanerem w Twojej sieci albo na USB i zapisuje je jako PDF albo jako obrazy.

1. Połóż stronę na szybie albo plik kartek w podajniku
2. Kliknij „Skanuj” albo naciśnij `Enter`
3. Zrób to jeszcze raz dla kolejnych stron
4. Kliknij „Zapisz…” albo naciśnij `Ctrl+S`

- „Skaner”: znaleziony skaner sam trafia na listę
- „Skąd”: z szyby albo z podajnika. Gdy tylko w podajniku jest papier, jest on wybrany, chyba że wybrano coś
  innego
- „Rozdzielczość”: jak dokładnie. 300 dpi wystarcza do listów, 600 do zdjęć. Więcej sprawia, że pliki są
  dużo większe
- „Papier”: jak duża jest strona. „W całości” to wszystko, czego sięga skaner

## Strony

Przyciski pod stroną obracają ją, przenoszą w inne miejsce między pozostałymi albo ją usuwają.

- `Page Up`, `Page Down`: strony, gdy klawiatura należy do strony
- `Ctrl+L`, `Ctrl+R`: obraca stronę w lewo albo w prawo
- `Delete`: usuwa stronę

W PDF wszystkie strony są w jednym pliku. Jako JPEG albo PNG każda strona staje się obrazem, a gdy jest ich
kilka, dostają numery. Wybierasz to tam, gdzie wpisujesz nazwę.

`Escape` zatrzymuje skaner. Gdy nie skanuje, klawisz ten zamyka okno, a przedtem pyta, jeśli są strony, które
nie zostały zapisane.

## Słowa

Pole „Słowa można wyszukiwać” jest zaznaczone. Słowa na każdej stronie są odczytywane po jej
zeskanowaniu i zapisywane w pliku PDF tam, gdzie nikt ich nie widzi. Dzięki temu można później
znaleźć list po tym, co w nim napisano, skopiować z niego tekst i odsłuchać go. Strona, która
leżała w skanerze odwrotnie, zostaje obrócona.

Dzieje się to na Twoim komputerze. Nic nie jest nigdzie wysyłane. Pismo ręczne nie jest
odczytywane, a w obrazach JPEG i PNG nie ma miejsca na słowa.

## Kopie

„Drukuj…” lub `Ctrl+P` przekazuje strony do okna, które [drukuje](print.md). Tam wybierasz drukarkę i liczbę
kopii. Strony zeskanowane z obu stron są drukowane z obu stron, jeśli drukarka to potrafi. Nie trzeba ich
do tego zapisywać.

## Skaner, który wymaga hasła

Wtedy pyta o nie okno dialogowe. Wiele skanerów chce tylko hasła, bez nazwy. Okno zapomina je, gdy je
zamkniesz, i nigdzie nie jest ono zapisywane. Jeśli okno mówi, że inni mogliby przeczytać hasło, skaner nie
szyfruje tego, co się do niego wysyła. Użyj wtedy takiego, które nie otwiera niczego innego.

Jeśli okno pyta, czy skaner jest nadal ten sam, to pokazuje on inny certyfikat niż wcześniej. To w porządku,
jeśli skonfigurowano go od nowa. Jeśli nikt tego nie zrobił, zapytaj osobę, która dba o sieć.

## Gdy nie znaleziono skanera

Działa ze skanerami, które mają na pudełku „AirPrint” albo „Mopria”, jak wiele drukarek ze skanerem. Te, które
potrzebują własnego sterownika, nie działają.

- Czy jest włączony i w tej samej sieci co ten komputer?
- „Dodaj skaner…” przyjmuje jego adres. Skaner pokazuje go w swoim menu, najczęściej pod „Sieć”
- Na kablu USB może minąć kilka sekund, zanim się pojawi

W terminalu są polecenia [scan](../commands/scan.md) i [scanners](../commands/scanners.md).
[ocr](../commands/ocr.md) odczytuje obrazy, które już masz.
