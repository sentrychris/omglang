<!-- Translated from English page 7a98ea17. -->

# Как писать программы

Язык этой системы называется OMG, и всё, что нужно для работы с ним, установлено.

Напишите это в [текстовом редакторе](../programs/edit.md) в файл `hello.omg`:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` запускает его, и терминал тоже:

    omg hello.omg

`omg --build hello.omg hello` делает из него программу, которая работает сама по себе.

## Язык за минуту

- `alloc x := 1` создаёт переменную, `x := 2` меняет её
- `emit x` пишет строку
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` — это список, `{name: "Ada", age: 36}` — словарь: `d.name`
- `f"{name} is {age}"` вставляет значения в текст
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` одно из двух
- `try { } except e { }` и `raise ValueError("no")`
- `# ...` предназначено тому, кто читает

Типы можно указать, и тогда они соблюдаются: `proc add(a: Int, b: Int): Int`.

## Модули

    import "std/str" as str
    emit str.split("a,b,c", ",")

В `/bin/std` есть модули для текстов, списков, файлов, путей, других программ, чисел, JSON, TOML, CSV, регулярных
выражений, тестов и не только. Каждый в начале говорит, что в нём есть.

## Поиск ошибок

- `omg --check hello.omg` ищет их, не запуская программу, а редактор делает это при каждом
  сохранении
- Ошибка во время работы называет файл, строку и то, кто кого вызвал
- `omg` без ничего позволяет пробовать, строка за строкой
- `omg --profile hello.omg` говорит, на что уходит время
- `omg --test tests` запускает тесты: см. [omg](../commands/omg.md)

Для программ из нескольких файлов есть [OMG Code](../programs/code.md). Он показывает ошибки,
пока вы пишете, и проходит программу строка за строкой.

## Программа для рабочего стола

Список программ показывает её, когда есть файл `~/.local/share/applications/hello.desktop`:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

А страница этой справки — это текстовый файл в
`~/.local/share/omg/help/en/programs/hello.md`.
