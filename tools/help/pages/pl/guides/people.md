<!-- Translated from English page 87373059. -->

# Osoby i hasła

Z komputera może korzystać kilka osób, każda z własnymi plikami, ustawieniami i programami.

Pierwszą dodaje się, gdy system uruchamia się po raz pierwszy. Tej osobie wolno zmieniać
system. Kolejne dodaje się na stronie „Osoby” w [ustawieniach](../programs/settings.md),
gdzie określa się też, komu jeszcze wolno to robić.

- Nikt nie może czytać plików innych osób, chyba że one na to pozwolą: zobacz
  [chmod](../commands/chmod.md).
- Hasło zmienia się na tej samej stronie albo poleceniem [passwd](../commands/passwd.md).
- Komputer z jedną osobą bez hasła uruchamia się bez pytania.
- Klawisz z logo i `L` blokują ekran. Po dziesięciu minutach blokuje się sam, jeśli masz
  hasło.

## Dla całego systemu

Instalowanie systemu, usługi i pliki innych osób wymagają większych uprawnień niż codzienna
praca. Programy proszą wtedy o **twoje** hasło i liczy się ono tylko ten jeden raz. W
terminalu robi to polecenie [admin](../commands/admin.md):

    admin service restart sound

Wpisuj hasło tylko wtedy, gdy przed chwilą zlecono coś, co go wymaga.

## Zapomniane hasło

Ktoś, komu wolno zmieniać system, może nadać ci nowe na stronie „Osoby”. Jeśli nie ma nikogo
innego, do plików na dysku można dotrzeć tylko z innego systemu: z ekranu logowania nie da
się obejść hasła.
