<!-- Translated from English page 13d86247. -->

# Planowanie zadań jednorazowych i cyklicznych

Komputer może coś dla ciebie zrobić o wybranej porze, raz albo wciąż na nowo, także gdy nie jesteś zalogowany. Musi być
wtedy włączony.

## Raz

[at](../commands/at.md) przyjmuje polecenia i wykonuje je później. Wpisz to w
[terminalu](terminal.md), a listę poleceń zakończ przez `Ctrl+D`:

    at 5pm
    cp -r ~/documents ~/copy

`atq` pokazuje, co czeka, a `atrm` to usuwa.

## Wciąż na nowo

[crontab](../commands/crontab.md) prowadzi tabelę z jednym wierszem na każde zadanie. To otwiera ją w
edytorze:

    crontab -e

Wiersz zaczyna się od minuty, godziny, dnia, miesiąca i dnia tygodnia, a `*` znaczy „zawsze”. Potem następuje
polecenie:

    30 9 * * mon-fri  sh ~/bin/report.sh
    @daily            sh ~/bin/tidy.sh

Pierwsze jest wykonywane w dni robocze o wpół do dziesiątej, i tylko gdy komputer jest wtedy włączony albo nie więcej niż
trzy godziny później. Drugie jest wykonywane raz dziennie i zostaje nadrobione, jeśli komputer był wyłączony.

`crontab --next` mówi, kiedy każde z nich zacznie się następnym razem, więc widać, czy wiersz znaczy to, o co
chodziło.

## Co z tego wyszło

Na ekranie nic się nie pojawia. To, co piszą polecenia, jest w pliku z twoją nazwą:

    less /var/log/cron/ada.log

Jeśli coś działa w terminalu, a o swojej porze nie, to może być program, którego nie ma w `/bin`, `/usr/bin`,
`/opt/bin` ani `~/.local/bin`: wpisz do tabeli jego pełną ścieżkę.

## Gdy zmienia się czas

Godziny są takie jak na zegarze pulpitu. Zadanie o wpół do trzeciej przychodzi o trzeciej w tę noc, w którą brakuje tej
godziny, i tylko raz w tę noc, w którą jest ona dwa razy.
