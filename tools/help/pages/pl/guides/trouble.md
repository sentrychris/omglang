<!-- Translated from English page db183d46. -->

# Kiedy coś nie działa

Czego spróbować i gdzie zajrzeć.

## Program nie odpowiada

Po pięciu sekundach jego okno blednie, a wiadomość pyta, czy go zakończyć. Jego przycisk na pasku ma „Zakończ program” w menu prawego
przycisku. [Monitor systemu](../programs/monitor.md) może zakończyć wszystko, co jest twoje, podobnie jak
[kill](../commands/kill.md) w terminalu. To, czego w nim nie zapisano, przepada; edytor tekstu mimo to zachowuje twój tekst.

## Pulpit nie odpowiada

`Ctrl+Alt+Backspace` kończy go razem ze wszystkimi programami i pokazuje ekran logowania.

## Komputer nie uruchamia się po aktualizacji

Uruchom go jeszcze raz: po nieudanej próbie system sprzed aktualizacji wraca sam. Aby wybrać ręcznie, przytrzymaj spację
podczas uruchamiania komputera. Jeśli nie uruchamia się żaden z dwóch, [dysk naprawi pendrive](install.md).

## Dysk jest pełny

Opróżnij kosz i sprawdź w programie [Miejsce na dysku](../programs/space.md), co jest duże. Dopóki nic się nie mieści, programy nie mogą
zapisywać.

## Pamięć jest pełna

Programy i to, co jest w nich otwarte, potrzebują pamięci. Gdy zostaje jej mało, mówi o tym komunikat i wymienia
program, który ma jej najwięcej: zamknij go albo coś z tego, co jest w nim otwarte. Gdy nie ma jej wcale, system
kończy program, który ma jej najwięcej, a komunikat mówi, który to był. [Monitor systemu](../programs/monitor.md)
pokazuje, ile ma każdy z nich.

## Brak sieci

Strona „Sieć” w ustawieniach mówi, co wie komputer. W terminalu:

    cat /proc/net/status

- `card none`: nie ma karty sieciowej albo OMG OS jej nie zna.
- `link down`: sprawdź kabel.
- Wi-Fi: [omg-wifi](../commands/omg-wifi.md) mówi, jaki jest stan i co ostatnio się nie udało.
- `state asking`: router nie przydzielił jeszcze adresu. Czy jest włączony?
- `state taken`: inny komputer ma adres, który wpisano ręcznie.
- Strona nie otwiera się po nazwie, ale inne tak: nie działa serwer, a nie twoja sieć.
- Inni nie mogą się połączyć z programem tutaj: potrzebuje reguły, zobacz [Sieć](network.md).

## Urządzenie z Bluetooth nie łączy się

Przytrzymaj jej przycisk Bluetooth albo włącznik, aż zacznie migać lampka: dopiero wtedy inni mogą
ją znaleźć. Potem naciśnij „Szukaj urządzeń” na stronie „Bluetooth” w ustawieniach. Ta sama strona
mówi, czy adapter komputera nie działa i dlaczego. Jeśli urządzenie było potem połączone z innym
komputerem, wybierz „Zapomnij…” i połącz je od nowa. O hasło zaszyfrowanego dysku komputer pyta,
zanim Bluetooth zacznie działać: do tego potrzebna jest klawiatura komputera albo taka z kablem.
Słuchawki połączone z telefonem często nie odpowiadają nikomu innemu: najpierw rozłącz je tam.

## Brak dźwięku

Czy jest wyciszony? Na pasku jest znak z głośnikiem, a w nim suwak dla każdego programu. Jeśli znaku nie ma, nie znaleziono karty
dźwiękowej albo usługa się zakończyła: `service log sound` mówi, dlaczego, a `admin service restart sound` uruchamia ją znowu.

## Inni mnie nie słyszą

Naciśnij „Wypróbuj mikrofon” na stronie „Dźwięk” w ustawieniach i mów: wskaźnik obok musi się poruszać. Jeśli prawie się nie
rusza, przesuń suwak nad nim w prawo. Jeśli jest kilka mikrofonów, wybierz właściwy. Niektóre zestawy słuchawkowe mają własny
wyłącznik. Dopóki jakiś program nasłuchuje, na pasku przy krawędzi ekranu jest czerwony mikrofon, a kliknięcie go mówi, który to
program.

## Złe litery

Wybierz swoją klawiaturę na stronie „Klawiatura” w ustawieniach. Na klawiaturach z dwoma alfabetami znak na pasku mówi, który jest
włączony.

## Polecenie mówi „Permission denied”

Plik należy do kogoś innego. `ls -l` mówi, do kogo. Dla plików samego systemu jest [admin](../commands/admin.md).

## Ktoś powinien na to spojrzeć

To mówi najwięcej komuś, kto zna system:

    uname -a
    dmesg > kernel.txt
    service > services.txt

Można to wysłać jako pliki. Najpierw je przeczytaj: mogą w nich być nazwy twoich plików i programów.
