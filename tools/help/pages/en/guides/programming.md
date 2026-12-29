# Writing programs

The language of this system is called OMG, and everything to work with it is
installed.

Write this with the [text editor](../programs/edit.md) into a file `hello.omg`:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` runs it, and so does the terminal:

    omg hello.omg

`omg --build hello.omg hello` makes a program of it that runs by itself.

## The language in a minute

- `alloc x := 1` makes a variable, `x := 2` changes it
- `emit x` writes a line
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` is a list, `{name: "Ada", age: 36}` a dict: `d.name`
- `f"{name} is {age}"` puts values into a text
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` one of two
- `try { } except e { }`, and `raise ValueError("no")`
- `# ...` is for whoever reads it

Types can be written, and hold: `proc add(a: Int, b: Int): Int`.

## Modules

    import "std/str" as str
    emit str.split("a,b,c", ",")

There are modules for texts, lists, files, paths, other programs, numbers, JSON,
TOML, CSV, regular expressions, tests and more in `/bin/std`. Each says at its top
what is in it.

## Finding mistakes

- `omg --check hello.omg` looks for them without running it, and the editor does
  so whenever you save
- A mistake while it runs says the file, the line, and who called whom
- `omg` alone lets you try things, one line at a time
- `omg --profile hello.omg` says where the time goes
- `omg --test tests` runs tests: see [omg](../commands/omg.md)

For programs of several files there is [OMG Code](../programs/code.md). It says what is
wrong while you write, and goes through a program line by line.

## A program for the desktop

The launcher shows it when there is a file `~/.local/share/applications/hello.desktop`:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

And a page of this help is a text file in
`~/.local/share/omg/help/en/programs/hello.md`.
