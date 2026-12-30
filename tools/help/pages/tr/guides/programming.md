<!-- Translated from English page 7a98ea17. -->

# Program yazmak

Bu sistemin dilinin adı OMG’dir ve onunla çalışmak için gereken her şey yüklüdür.

Bunu [metin düzenleyici](../programs/edit.md) ile `hello.omg` adlı bir dosyaya yazın:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` onu çalıştırır, terminal de öyle:

    omg hello.omg

`omg --build hello.omg hello` ondan kendi başına çalışan bir program yapar.

## Bir dakikada dil

- `alloc x := 1` bir değişken oluşturur, `x := 2` onu değiştirir
- `emit x` bir satır yazar
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` bir listedir, `{name: "Ada", age: 36}` bir sözlüktür: `d.name`
- `f"{name} is {age}"` değerleri bir metne koyar
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` ikisinden biri
- `try { } except e { }` ve `raise ValueError("no")`
- `# ...` okuyan içindir

Türler yazılabilir ve o zaman geçerli olur: `proc add(a: Int, b: Int): Int`.

## Modüller

    import "std/str" as str
    emit str.split("a,b,c", ",")

`/bin/std` içinde metinler, listeler, dosyalar, yollar, başka programlar, sayılar, JSON, TOML, CSV, düzenli ifadeler,
testler ve daha fazlası için modüller vardır. Her biri başında içinde ne olduğunu söyler.

## Hataları bulmak

- `omg --check hello.omg` programı çalıştırmadan hata arar; düzenleyici bunu her kaydettiğinizde
  yapar
- Çalışırken oluşan bir hata dosyayı, satırı ve kimin kimi çağırdığını söyler
- `omg` tek başına, bir şeyleri satır satır denemenizi sağlar
- `omg --profile hello.omg` zamanın nereye gittiğini söyler
- `omg --test tests` testleri çalıştırır: bkz. [omg](../commands/omg.md)

Birden çok dosyadan oluşan programlar için [OMG Code](../programs/code.md) vardır. Siz yazarken neyin
yanlış olduğunu söyler ve programı satır satır izler.

## Masaüstü için bir program

`~/.local/share/applications/hello.desktop` dosyası varsa program listesi onu gösterir:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

Bu yardımın bir sayfası da `~/.local/share/omg/help/en/programs/hello.md` içindeki bir metin
dosyasıdır.
