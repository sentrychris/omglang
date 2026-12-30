<!-- Translated from English page 1267be56. -->

# Sieć

Jak komputer trafia do sieci i kto może się z nim łączyć.

Z kablem do routera nie trzeba nic robić: router daje komputerowi adres. Bez kabla jest Wi-Fi, z kartami i adapterami, które
OMG OS zna.

- Strona „Sieć” w [ustawieniach](../programs/settings.md) pokazuje, jak komputer jest połączony. Tam też można nadać mu adres ręcznie,
  jeśli ktoś o to prosił.
- [Przeglądarka](../programs/browser.md) otwiera strony.
- Gdy to nie działa, zobacz [Kiedy coś nie działa](trouble.md).

## Sieci bezprzewodowe

Z kartą lub adapterem Wi-Fi, które OMG OS zna, na pasku jest znak. Kliknięcie go pokazuje sieci, które tu są; wybierz swoją, wpisz jej
hasło, a komputer odtąd łączy się z nią sam. „Zapomnij” sprawia, że zapomina sieć i hasło. Strona „Sieć” w ustawieniach ma tę samą listę,
a w terminalu jest to [omg-wifi](../commands/omg-wifi.md).

- Komputer zna na razie dwa rodzaje: karty Intel Wireless-AC 9461, 9462 i 9560, AX101, AX201 i AX211 w laptopach z procesorem Intel od 10. do 14. generacji oraz AX200 i AX210
  w dowolnym komputerze, oraz adaptery USB
  z układem MT7601U. **Prawdziwa karta 9461 połączyła się dotąd z jedną siecią**, hotspotem telefonu; adaptera USB nikt nie próbował. Daj nam
  znać, jak poszło z twoim.
- Jedne i drugie potrzebują pliku od producenta. OMG OS go ma, więc nie trzeba nic robić.
- Działają WPA2 i WPA3 z hasłem oraz sieci bez hasła. Sieci firmowe, w których każdy ma nazwę i hasło, jeszcze nie, a WEP nigdy nie będzie: nie
  chroni niczego.
- Gdy w komputerze jest też kabel, używany jest kabel.

**Hasło jest dobre, a komputer się nie łączy.** Zaznacz „Pokaż hasło” i przyjrzyj mu się. „Klawiatura” obok mówi, jakiej klawiatury spodziewa się
komputer: na innej `@`, `"` i `#` są gdzie indziej. Niektóre sieci, w blokach i hotelach, wpuszczają tylko urządzenia, które znają.
Strona „Sieć” w ustawieniach pokazuje adres MAC, który wpisuje się tam, w ich aplikacji lub na ich stronie.

## Kto może się łączyć

Inne komputery nie mogą niczego zacząć z tym: wszyscy są odrzucani, a odpowiedź dostaje tylko ping z tej samej sieci. Nie ma to znaczenia dla
tego, co zaczynasz tutaj, na przykład dla otwarcia strony.

Program, z którym inni mają się łączyć, potrzebuje reguły. Ten, `hello.omg`, odpowiada każdej przeglądarce jednym wierszem:

    ;;;omg
    alloc door := tcp_listen("0.0.0.0", 8000)
    loop true {
        alloc caller := tcp_accept(door)
        tcp_write(caller, string_bytes("HTTP/1.0 200 OK\r\n\r\nHello\n"))
        tcp_close(caller)
    }

Uruchom go przez `omg hello.omg`. Strona „Zapora sieciowa” w ustawieniach ma przycisk „Dodaj…”: wybierz „Inny port” i wpisz 8000. W drugim terminalu
jest to

    admin firewall allow tcp 8000 from network

Inne komputery w domu znajdują go teraz pod `http://ADDRESS:8000`, z adresem, który pokazuje strona „Sieć” w ustawieniach.

Strona wypisuje reguły, a pod nimi, kto chciał się połączyć z programem tutaj i został odrzucony; polecenie to [firewall](../commands/firewall.md).
`admin firewall remove 1` usuwa pierwszą regułę.

Aby zalogować się do tego komputera z innego albo kopiować pliki, włącz „Inni mogą się tu logować” na stronie „Zdalne logowanie” w ustawieniach.
Otwiera to też dla tego zaporę i mówi, co wpisać na drugim komputerze. Zobacz też [sshd](../commands/sshd.md).
