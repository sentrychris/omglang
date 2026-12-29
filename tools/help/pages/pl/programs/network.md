<!-- Translated from English page 4c6983a3. -->

# Foldery sieciowe

Otwiera foldery innych komputerów: z Windows, z NAS i komputerów z SSH.

Okno wymienia komputery w Twojej sieci, które mają foldery dla innych. Dwa kliknięcia komputera pokazują jego
foldery, a dwa kliknięcia folderu otwierają go. Wtedy pokazuje go [menedżer plików](files.md), a każdy program może
tam otwierać i zapisywać pliki. W menedżerze plików folder jest po lewej, a „Foldery sieciowe…” w jego menu „Przejdź”
otwiera to okno.

- Komputer, którego nie ma na liście, można otworzyć po adresie, na przykład `smb://nas/photos` albo
  `sftp://ada@nas/srv/music`
- Za pierwszym razem komputer z SSH pokazuje swój klucz. Porównaj go z tym, który pokazuje sam komputer. Pytanie pada
  tylko raz
- „Jako gość”: bez nazwy użytkownika, tam gdzie drugi komputer na to pozwala
- „Usuń z listy”: zapomina adres otwarty wcześniej

Twoje hasło nie jest nigdzie przechowywane: gdy to okno zostanie zamknięte, przy następnym folderze pada pytanie o nie
jeszcze raz. Po wylogowaniu wszystkie foldery są zamykane.

## Gdy coś nie działa

- **Nikogo nie znaleziono**: wiele komputerów nie mówi, że są. Spróbuj adresu
- **Nazwa albo hasło się nie zgadza**: liczy się Twoja nazwa na drugim komputerze. W Windows jest to często adres
  e-mail tamtejszego konta
- **Zna tylko stary SMB 1**: ta droga nie jest bezpieczna i tutaj jej nie ma. Często w ustawieniach drugiego komputera
  można wybrać nowszą
- **Przestał odpowiadać**: programy dostają błąd po kilku sekundach. Folder działa znowu, gdy komputer wróci

Stąd nie można jeszcze udostępniać folderów. Przez SSH inne komputery mogą dotrzeć do Twoich: zobacz
[sshd](../commands/sshd.md). W terminalu jest [omg-folder](../commands/omg-folder.md).
