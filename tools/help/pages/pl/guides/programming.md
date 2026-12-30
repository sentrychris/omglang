<!-- Translated from English page 7a98ea17. -->

# Pisanie programów

Język tego systemu nazywa się OMG, a wszystko, co potrzebne do pracy z nim, jest zainstalowane.

Napisz to w [edytorze tekstu](../programs/edit.md) do pliku `hello.omg`:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` go uruchamia, a terminal też:

    omg hello.omg

`omg --build hello.omg hello` robi z niego program, który działa sam.

## Język w minutę

- `alloc x := 1` tworzy zmienną, `x := 2` ją zmienia
- `emit x` pisze wiersz
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` to lista, `{name: "Ada", age: 36}` to słownik: `d.name`
- `f"{name} is {age}"` wstawia wartości do tekstu
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` jedno z dwóch
- `try { } except e { }` i `raise ValueError("no")`
- `# ...` jest dla tych, którzy to czytają

Typy można zapisać, a wtedy obowiązują: `proc add(a: Int, b: Int): Int`.

## Moduły

    import "std/str" as str
    emit str.split("a,b,c", ",")

W `/bin/std` są moduły do tekstów, list, plików, ścieżek, innych programów, liczb, JSON, TOML, CSV, wyrażeń regularnych,
testów i nie tylko. Każdy mówi na początku, co w nim jest.

## Szukanie błędów

- `omg --check hello.omg` szuka ich bez uruchamiania programu, a edytor robi to przy każdym
  zapisie
- Błąd podczas działania podaje plik, wiersz i to, kto kogo wywołał
- Samo `omg` pozwala próbować, wiersz po wierszu
- `omg --profile hello.omg` mówi, na co idzie czas
- `omg --test tests` uruchamia testy: zobacz [omg](../commands/omg.md)

Do programów złożonych z kilku plików jest [OMG Code](../programs/code.md). Pokazuje błędy już
podczas pisania i przechodzi przez program wiersz po wierszu.

## Program na pulpit

Lista programów pokazuje go, gdy istnieje plik `~/.local/share/applications/hello.desktop`:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

A strona tej pomocy to plik tekstowy w
`~/.local/share/omg/help/en/programs/hello.md`.
