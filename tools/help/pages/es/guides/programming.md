<!-- Translated from English page 7a98ea17. -->

# Escribir programas

El lenguaje de este sistema se llama OMG, y todo lo necesario para trabajar con él está instalado.

Escriba esto con el [editor de texto](../programs/edit.md) en un archivo `hello.omg`:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` lo ejecuta, y el terminal también:

    omg hello.omg

`omg --build hello.omg hello` hace con ello un programa que funciona por sí solo.

## El lenguaje en un minuto

- `alloc x := 1` crea una variable, `x := 2` la cambia
- `emit x` escribe una línea
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` es una lista, `{name: "Ada", age: 36}` un diccionario: `d.name`
- `f"{name} is {age}"` pone valores en un texto
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` uno de los dos
- `try { } except e { }`, y `raise ValueError("no")`
- `# ...` es para quien lo lea

Se pueden escribir los tipos, y entonces se cumplen: `proc add(a: Int, b: Int): Int`.

## Módulos

    import "std/str" as str
    emit str.split("a,b,c", ",")

En `/bin/std` hay módulos para textos, listas, archivos, rutas, otros programas, números, JSON, TOML, CSV,
expresiones regulares, pruebas y más. Cada uno dice al principio lo que contiene.

## Encontrar errores

- `omg --check hello.omg` los busca sin ejecutarlo, y el editor lo hace cada vez que usted
  guarda
- Un error durante la ejecución dice el archivo, la línea y quién llamó a quién
- `omg` solo permite probar cosas, línea a línea
- `omg --profile hello.omg` dice en qué se va el tiempo
- `omg --test tests` ejecuta pruebas: vea [omg](../commands/omg.md)

Para programas de varios archivos está [OMG Code](../programs/code.md). Dice qué está mal
mientras escribe, y recorre un programa línea a línea.

## Un programa para el escritorio

El lanzador lo muestra cuando hay un archivo `~/.local/share/applications/hello.desktop`:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

Y una página de esta ayuda es un archivo de texto en
`~/.local/share/omg/help/en/programs/hello.md`.
