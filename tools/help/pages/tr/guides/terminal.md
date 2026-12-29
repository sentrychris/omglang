<!-- Translated from English page 98553190. -->

# Terminal

Komut yazdığınız ve bilgisayarın harflerle yanıt verdiği bir pencere.

Program listesinde “Terminal” programını açın. Sizi bekleyen satır `$` ile biter. Şunu yazıp
`Enter` tuşuna basın:

    ls

Bunlar dosyalarınızın adlarıdır. Komut bir sözcüktür, arkasında duran da daha fazlasını
söyler: `ls -l Pictures` Pictures klasörünü boyutlar ve tarihlerle listeler.

## İlk on

- [ls](../commands/ls.md): bir klasörde ne var
- [cd](../commands/sh.md): bir klasöre girer: `cd Pictures`, `cd ..` yine dışarı, `cd` eve
- [pwd](../commands/pwd.md): neredesiniz
- [cat](../commands/cat.md), [less](../commands/less.md): bir metni gösterir; less içinde
  `q` bitirir
- [cp](../commands/cp.md), [mv](../commands/mv.md), [rm](../commands/rm.md): kopyalar,
  taşır, siler; burada çöp kutusu yoktur
- [mkdir](../commands/mkdir.md): klasör oluşturur
- [grep](../commands/grep.md): içinde bir sözcük geçen satırlar
- [nano](../commands/nano.md): bir metni hemen burada değiştirir; [vi](../commands/vi.md) de vardır
- [man](../commands/man.md): bir komutun sayfası: `man cp`

## Daha az yazmak

- `Tab` bir adı tamamlar, iki kez basılınca olabilecekleri gösterir
- `Up` önceki komutu geri getirir, `Ctrl+R` daha eski birini arar
- `!!` son komutun yerini tutar: `admin !!` onu yönetici olarak yeniden çalıştırır
- `*` herhangi harflerin yerini tutar: `ls *.jpg`
- Dosyalar, Dosyalar programından terminale sürüklenebilir

İçinde boşluk olan bir ad tırnak ister: `cat "my letter.txt"`.

## Bir şeyi durdurmak

- `Ctrl+C` çalışan programı bitirir
- `Ctrl+Z` onu bekletir; `fg` onu sürdürür, `bg` de öyle ama arka planda
- `Ctrl+D` boş bir satırda çıkar

## Komutları birleştirmek

Bir komutun yazdığını, aralarında `|` varsa bir sonraki okuyabilir. Bir klasörün en büyük
beş dosyası:

    du -a Pictures | sort -n -r | head -n 5

`>` ise bunu bir dosyaya yazar:

    ls -l > list.txt

O zaman `list.txt` içinde ne varsa gider; `>>` sonuna ekler.

## Kendi komutunuz

Satırları bir dosyaya yazın, örneğin `hello`:

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

ve onu bir program yapın:

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md) bütün dili kısaca anlatır.
