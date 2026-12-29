<!-- Translated from English page 24c44ea6. -->

# Zaplanowane zadania

Przypomina o czymś albo coś robi o wybranej porze: raz albo wciąż na nowo.

- „Dodaj…” pyta, co i kiedy. Przypomnienie pojawia się na pulpicie i zostaje, dopóki go nie
  zamkniesz. Polecenie to coś, co można wpisać w [terminalu](../guides/terminal.md)
- „Zmień…” albo dwa kliknięcia: inny tekst lub inna pora
- „Wyłącz”: zostaje na liście i nie jest wykonywane, dopóki go znowu nie włączysz
- „Zrób to teraz” wypróbowuje je. O swojej porze i tak zostanie wykonane
- `F5`: sprawdza jeszcze raz. Dzieje się to też samo co kilka sekund

Komputer musi być włączony. To, co miało być zrobione, gdy był wyłączony, jest nadrabiane w
ciągu trzech godzin. To, co jest robione „Raz” albo „Raz dziennie, bez względu na porę”, jest
nadrabiane nawet dużo później. Jeśli nikt nie jest zalogowany, przypomnienie czeka na
zalogowanie.

## Ostatnio wykonane

Co się stało z zadaniami. Wybierz jedno, aby zobaczyć, co wypisało. Polecenie, które działa w
terminalu, a tutaj nie, często potrzebuje pełnej ścieżki, na przykład `~/bin/report.sh`. Nie
może otworzyć okna.

## To samo w terminalu

To, co jest robione wciąż na nowo, to wiersz w tabeli [crontab](../commands/crontab.md), a to,
co jest robione raz, to zadanie [at](../commands/at.md). Okno pokazuje wszystkie, bez względu
na to, kto je zapisał. W tabeli komentarz nad wierszem jest jego nazwą, a wiersz, który
zaczyna się od `#`, jest wyłączony. Więcej mówi strona
[Robienie czegoś o ustalonych porach](../guides/times.md).
