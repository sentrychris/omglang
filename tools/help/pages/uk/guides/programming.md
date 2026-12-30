<!-- Translated from English page 7a98ea17. -->

# Як писати програми

Мова цієї системи називається OMG, і все, що потрібно для роботи з нею, встановлено.

Напишіть це в [текстовому редакторі](../programs/edit.md) у файл `hello.omg`:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` запускає його, і термінал теж:

    omg hello.omg

`omg --build hello.omg hello` робить з нього програму, яка працює сама по собі.

## Мова за хвилину

- `alloc x := 1` створює змінну, `x := 2` змінює її
- `emit x` пише рядок
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` — це список, `{name: "Ada", age: 36}` — словник: `d.name`
- `f"{name} is {age}"` вставляє значення в текст
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` одне з двох
- `try { } except e { }` і `raise ValueError("no")`
- `# ...` призначено тому, хто читає

Типи можна вказати, і тоді вони діють: `proc add(a: Int, b: Int): Int`.

## Модулі

    import "std/str" as str
    emit str.split("a,b,c", ",")

У `/bin/std` є модулі для текстів, списків, файлів, шляхів, інших програм, чисел, JSON, TOML, CSV, регулярних виразів,
тестів і не тільки. Кожен на початку каже, що в ньому є.

## Пошук помилок

- `omg --check hello.omg` шукає їх, не запускаючи програму, а редактор робить це під час кожного
  збереження
- Помилка під час роботи називає файл, рядок і те, хто кого викликав
- `omg` без нічого дає змогу пробувати, рядок за рядком
- `omg --profile hello.omg` каже, на що йде час
- `omg --test tests` запускає тести: див. [omg](../commands/omg.md)

Для програм із кількох файлів є [OMG Code](../programs/code.md). Він показує помилки, поки ви
пишете, і проходить програму рядок за рядком.

## Програма для стільниці

Список програм показує її, коли є файл `~/.local/share/applications/hello.desktop`:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

А сторінка цієї довідки — це текстовий файл у
`~/.local/share/omg/help/en/programs/hello.md`.
