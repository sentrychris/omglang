<!-- Translated from English page 00211888. -->

# Oprogramowanie

Znajduje programy, instaluje je, pobiera nowe wersje i je usuwa.

Programy pochodzą ze źródeł. Źródło ktoś prowadzi: znajomy, szkoła, projekt. OMG OS nie ma
żadnego, więc najpierw trzeba je dodać przyciskiem „Dodaj źródło…”. Program prosi o wybraną
przez ciebie nazwę i o adres, który ci podano.

Zainstalowany program może zrobić wszystko, co ty, także czytać i usuwać twoje pliki. Jeśli
jest zainstalowany dla wszystkich, dotyczy to plików każdej z tych osób. Dodawaj tylko
źródła osób, którym ufasz. Przy dodawaniu źródła widać jego klucz: porównaj go z tym, który
właściciel podał ci inną drogą.

- Kliknij program, aby o nim przeczytać, a potem „Zainstaluj”
- „Zainstalowane” po lewej pokazuje, co masz. Liczba obok mówi, ile z nich ma nowszą wersję,
  a „Aktualizuj wszystko” ją pobiera
- „Usuń…” zabiera program. To, co nim zrobiono, zostaje
- „Zainstaluj dla wszystkich…” jest dla tych, którzy mogą zmieniać system, i pyta o hasło.
  Wtedy program mają wszyscy, którzy używają komputera
- `Ctrl+F` przechodzi do pola wyszukiwania
- `F5` szuka nowych programów i wersji

Program jest budowany na twoim komputerze z kodu źródłowego, co może potrwać minutę. Możesz
zamknąć okno albo to zatrzymać: wtedy nic się nie zmieni.

To, co instalujesz przyciskiem „Zainstaluj”, jest tylko dla ciebie, w folderze `.local`
twojego folderu domowego. To, co zainstalowano dla wszystkich, jest w `/opt`, a
zaktualizować lub usunąć to mogą tylko ci, którzy mogą zmieniać system. Jedno i drugie od
razu jest na liście programów. W terminalu to samo robi polecenie
[omg-pkg](../commands/omg-pkg.md).
