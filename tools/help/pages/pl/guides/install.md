<!-- Translated from English page a955b7d9. -->

# Instalacja

Jak OMG OS trafia z pendrive’a lub obrazu na dysk komputera.

OMG OS może zająć cały dysk, a wtedy **wszystko, co na nim jest, zostanie utracone**. Może też
użyć wolnego miejsca na dysku z Windows lub Linuksem i zostawić resztę bez zmian. Jedno i
drugie wypróbowano tylko w maszynach wirtualnych, nigdy na prawdziwym komputerze: użyj takiego,
którego dysk można stracić, albo najpierw [zrób kopię](files.md) wszystkich plików.

1. Uruchom komputer z pendrive’a lub obrazu.
2. Otwórz „Instalacja OMG OS” na liście programów albo wpisz `admin omg-install` w terminalu.
3. Wybierz dysk. Te, których nie można użyć, mówią dlaczego. Jeśli jest dość wolnego miejsca,
   wybierz, czy wszystko na nim ma zostać.
4. Nadaj komputerowi nazwę i powiedz, gdzie stoi.
5. Powiedz, czy pliki mają być zaszyfrowane. Wtedy nie odczyta ich nikt, kto zabierze dysk, a
   komputer pyta o hasło przy każdym uruchomieniu. **Jeśli je zapomnisz, pliki przepadną.**
   Później nie można tego zmienić.
6. Ostatnie pytanie jeszcze raz pokazuje, który to dysk, co przepadnie, a co zostanie, i mówi,
   jakie słowa trzeba wpisać. Wcześniej nic nie jest zapisywane.

Potem zapisuje, czyta wszystko z powrotem i porównuje. Wyjmij pendrive i uruchom komputer
ponownie. Nowy system zapyta, kto go używa.

Dysk musi mieć miejsce na dwa systemy, bo [aktualizacja](../commands/omg-update.md) trafia obok
tego, który działa, i około 150 MB więcej. Mogą go uruchomić komputery z BIOS-em i z UEFI, ale
nie wtedy, gdy włączony jest Secure Boot: wyłącza się go w ustawieniach komputera.

## Obok Windows lub Linuksa

Komputer musi uruchamiać się z UEFI, a na dysku musi być co najmniej 1 GB, który nie należy do
żadnej partycji. Przedtem:

- **Skopiuj swoje pliki** w inne miejsce. Błąd w tablicy dysku sprawia, że nie da się odczytać
  niczego
- **Zrób miejsce**: w Windows program do zarządzania dyskami potrafi zmniejszyć partycję. To,
  co się zwolni, zostaw tak, jak jest
- **Przygotuj klucz odzyskiwania**, jeśli Windows szyfruje swój dysk (BitLocker). Może potem o
  niego zapytać
- **Wyłącz Windows całkowicie**: przytrzymaj przy tym klawisz Shift. Inaczej tylko śpi, a jego
  pliki są nadal otwarte

Gdy komputer się uruchamia, OMG OS przez pięć sekund pokazuje inne systemy, a cyfra uruchamia
jeden z nich. Także pulpit może uruchomić je ponownie, tam gdzie się go wyłącza.
[omg-start](../commands/omg-start.md) zmienia kolejność.

## Zainstalowany system już się nie uruchamia

Uruchom komputer z pendrive’a, otwórz „Instalacja OMG OS”, wybierz dysk i „Napraw system, który
na nim jest”. System z pendrive’a trafi obok tego na dysku. Wszystko w `/home` i `/etc`
zostaje. Nowsza wersja z pendrive’a trafia na dysk w ten sam sposób.

Jeśli okno mówi zamiast tego, że jego pliki są uszkodzone, nie można go naprawić, a „Kontynuuj”
wymaże dysk. Czy jeszcze się uruchamia? Najpierw utwórz w nim [kopię
zapasową](../programs/backup.md) na innym pendrivie: powie ona, których plików nie udało się
zapisać. Potem zainstaluj OMG OS od nowa i odzyskaj swoje pliki z kopii zapasowej.

[omg-install](../commands/omg-install.md) mówi, co można zrobić w terminalu.
