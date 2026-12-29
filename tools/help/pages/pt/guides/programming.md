<!-- Translated from English page 7a98ea17. -->

# Escrever programas

A linguagem deste sistema se chama OMG, e tudo o que é preciso para trabalhar com ela está instalado.

Escreva isto com o [editor de texto](../programs/edit.md) num arquivo `hello.omg`:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` o executa, e o terminal também:

    omg hello.omg

`omg --build hello.omg hello` faz dele um programa que funciona sozinho.

## A linguagem em um minuto

- `alloc x := 1` cria uma variável, `x := 2` a muda
- `emit x` escreve uma linha
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` é uma lista, `{name: "Ada", age: 36}` um dicionário: `d.name`
- `f"{name} is {age}"` coloca valores num texto
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` um dos dois
- `try { } except e { }`, e `raise ValueError("no")`
- `# ...` é para quem lê

Os tipos podem ser escritos, e então valem: `proc add(a: Int, b: Int): Int`.

## Módulos

    import "std/str" as str
    emit str.split("a,b,c", ",")

Há em `/bin/std` módulos para textos, listas, arquivos, caminhos, outros programas, números, JSON, TOML, CSV,
expressões regulares, testes e mais. Cada um diz no começo o que há nele.

## Encontrar erros

- `omg --check hello.omg` procura por eles sem executar o programa, e o editor faz isso sempre que você
  salva
- Um erro durante a execução diz o arquivo, a linha, e quem chamou quem
- `omg` sozinho permite experimentar coisas, uma linha por vez
- `omg --profile hello.omg` diz para onde vai o tempo
- `omg --test tests` executa testes: veja [omg](../commands/omg.md)

Para programas de vários arquivos existe o [OMG Code](../programs/code.md). Ele diz o que está
errado enquanto você escreve, e percorre um programa linha por linha.

## Um programa para a área de trabalho

A lista de programas o mostra quando há um arquivo `~/.local/share/applications/hello.desktop`:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

E uma página desta ajuda é um arquivo de texto em
`~/.local/share/omg/help/en/programs/hello.md`.
