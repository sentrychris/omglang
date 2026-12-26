<!-- Translated from English page 6cd4b5ca. -->

# Pendrive’y

Otwiera, wysuwa, wymazuje i szyfruje podłączone pendrive’y.

Wybierz jeden z listy i naciśnij jeden z przycisków pod nią:

- **Pokaż pliki**: otwiera pendrive w programie [Pliki](files.md)
- **Wysuń**: zapisuje wszystko i mówi, kiedy pendrive można wyjąć albo że jakiś program jeszcze
  go używa
- **Otwórz…**: dla zaszyfrowanego pendrive’a, po podaniu hasła. Jeśli zaszyfrował go Windows
  (BitLocker), otwiera go też klucz odzyskiwania, a jego pliki można tylko czytać
- **Hasło…**: nadaje zaszyfrowanemu pendrive’owi inne hasło
- **Wymaż…**: robi pendrive od nowa. **Wszystko, co na nim jest, zostanie utracone.** Pyta o
  nazwę i o format

Format to FAT32 albo exFAT. FAT32 odczyta każde urządzenie, ale plik może mieć najwyżej 4 GB.
exFAT przyjmuje pliki każdej wielkości, a stare urządzenia go nie znają.

Z opcją „Zaszyfruj go hasłem” nikt nie odczyta pendrive’a bez hasła. OMG OS i Linux mogą go
otworzyć, Windows nie. **Jeśli zapomnisz hasła, pliki przepadną.**

Wymazanie nie usuwa starych plików, tylko informację, gdzie one są. Ktoś z odpowiednimi
narzędziami może je znaleźć, chyba że pendrive był już wcześniej zaszyfrowany.

W terminalu to samo robi [omg-sticks](../commands/omg-sticks.md).
