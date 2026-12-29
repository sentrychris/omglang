<!-- Translated from English page ef7e0d4e. -->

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

## Gdy nie znaleziono skanera

Działa ze skanerami, które mają na pudełku „AirPrint” albo „Mopria”, jak wiele drukarek ze skanerem. Te, które
potrzebują własnego sterownika, nie działają.

- Czy jest włączony i w tej samej sieci co ten komputer?
- „Dodaj skaner…” przyjmuje jego adres. Skaner pokazuje go w swoim menu, najczęściej pod „Sieć”
- Na kablu USB może minąć kilka sekund, zanim się pojawi

W terminalu są polecenia [scan](../commands/scan.md) i [scanners](../commands/scanners.md).
