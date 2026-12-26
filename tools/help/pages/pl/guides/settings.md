<!-- Translated from English page aa11021e. -->

# Ustawienia

Kolory, rozmiar, klawiatura, zegar, dźwięk, sieć i osoby są w jednym oknie, które na liście programów nazywa się
Ustawienia.

To, co zmienisz, działa od razu i tylko dla ciebie. Sieć i lista osób należą do komputera, dlatego program pyta tam o twoje
hasło.

- **Wszystko jest za małe**: strona „Wygląd” powiększa wszystko, nawet trzykrotnie.
- **Trudno coś zobaczyć, usłyszeć albo nacisnąć**: strona „Ułatwienia dostępu”. Zobacz
  [Wzrok, słuch i ręce](access.md).
- **Zły język**: strona „Język”. Pulpit zmienia się od razu, program przy następnym uruchomieniu.
- **Jasno albo ciemno** oraz kolor lub obraz tła: też „Wygląd”.
- **Pojawiają się złe litery**: strona „Klawiatura” ma listę 118 klawiatur. Zobacz
  [Języki i klawiatury](languages.md).
- **Zegar myli się o godziny**: wybierz swoje miejsce na stronie „Data i godzina”. Gdy zły jest sam czas, w terminalu
  ustawia go `admin date -s "2026-12-25 18:30"`.
- **Brak sieci**: zobacz [Kiedy coś nie działa](trouble.md).
- **Ekran się blokuje** po dziesięciu minutach bez naciśnięcia klawisza, u osób, które mają hasło. W części „Wygląd” jeszcze
  nie można tego zmienić: wpisz `lock = 30` w poniższym pliku, aby było to pół godziny, albo `0`, aby nigdy.

Wszystko to jest w pliku `~/.config/omg/desktop.toml`, który można też zmieniać w edytorze. Sekundę później pulpit już o tym
wie.
