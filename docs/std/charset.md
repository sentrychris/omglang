<!-- Made from std/charset.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/charset

Text that is not UTF-8: files of older programs, mails, web pages.

```omg
import "std/charset" as charset

charset.decode([71, 114, 252, 223, 101], "latin1")     # "Grüße"
length(charset.encode("Grüße", "UTF-16LE"))            # 10

alloc rows := csv.parse(charset.decode(read_bytes("export.csv"), "windows-1252"))
```

A String in OMG is always UTF-8. Bytes that somebody else wrote may stand for characters in another way, by one of about
60 character sets, and they do not say in which. When you know it, `decode` reads them:

| From | Mostly |
| --- | --- |
| Excel and other programs of Windows | `windows-1252` in the west of Europe and America, `windows-1250` in the middle, `windows-1251` for Cyrillic; `UTF-16LE` for "Unicode text" |
| DOS and the command line of Windows | `cp437`, `cp850`, `cp852`, `cp866` |
| Japan, China, Taiwan, Korea | `Shift_JIS` or `EUC-JP`, `GB18030`, `Big5`, `EUC-KR`; mails from Japan `ISO-2022-JP` |
| databases and devices | `ISO-8859-1`, also called Latin-1 |

When a stranger said it, who may be wrong, take `text`: it never fails. When nobody said it, `guess` looks which languages
the text could be in.

Names are taken as people write them: `"latin1"`, `"ISO_8859-1"` and `"iso-8859-1"` are the same set. UTF-7 and EBCDIC
are not known here.

A mark at the beginning of a file that says how it is written (a byte order mark) is not part of the text: reading leaves it
out, and writing puts one there only when it is asked for.

| | |
| --- | --- |
| [`decode`](#decode) | The text that bytes stand for in a character set. |
| [`text`](#text) | The text of bytes of which a stranger says that they are `label`, as in the header of a mail or a web page. |
| [`Decoder`](#decoder) | Reads a text that comes in pieces, for files that do not fit into memory. |
| [`Decoder.add`](#decoderadd) | The text of the next bytes, as far as it can be told. |
| [`Decoder.end`](#decoderend) | The rest of the text. |
| [`Reader`](#reader) | A file or connection in another character set, read as if it were UTF-8. |
| [`Reader.read`](#readerread) | Text in UTF-8, at least one byte and at most `most`; none at the end. |
| [`Reader.close`](#readerclose) | Closes the source. |
| [`encode`](#encode) | The bytes that stand for a text in a character set. |
| [`guess`](#guess) | In which character set these bytes most likely are. |
| [`name_of`](#name_of) | The name that this module has for a set, or `none` for one that is not known. |
| [`names`](#names) | The names of all sets that are known. |

## decode

```omg
charset.decode(b: List | String, name: String := "UTF-8", options: Dict := {}): String
```

The text that bytes stand for in a character set. Bytes that mean nothing there are a ValueError that says where; with the
option `replace` a text of your choice is put there.

```omg
charset.decode([0x83, 0x65, 0x83, 0x58, 0x83, 0x67], "Shift_JIS")     # "テスト"
charset.decode([97, 0x81, 98], "windows-1252")                        # ValueError
charset.decode([97, 0x81, 98], "windows-1252", {replace: "?"})        # "a?b"
charset.decode([97], "klingon")                                       # ValueError
```

Without a name the bytes have to be UTF-8, and this is the way to make sure of that: `bytes_to_string` does not look.

```omg
charset.decode([0xC3, 0xA9])               # "é"
charset.decode([0xC3])                     # ValueError
```

## text

```omg
charset.text(b: List | String, label: String := ""): String
```

The text of bytes of which a stranger says that they are `label`, as in the header of a mail or a web page. It never fails:

1. A mark at the beginning counts for more than the label.
2. The label is read as browsers read it: `iso-8859-1` means `windows-1252`, because most who write it mean that.
3. Without a label, with one that nobody knows, and with one that says ASCII or UTF-8 and cannot be true, it is UTF-8 if it can
   be that, and otherwise what `guess` says.
4. What still means nothing becomes `"\uFFFD"`.

For example:

```omg
charset.text([71, 114, 252, 223, 101], "iso-8859-1")   # "Grüße"
charset.text([71, 114, 252, 223, 101], "utf-8")        # "Grüße"
charset.text([71, 114, 252, 223, 101])                 # "Grüße"
```

## Decoder

```omg
charset.Decoder(name: String := "UTF-8", options: Dict := {})
```

Reads a text that comes in pieces, for files that do not fit into memory. A character may be cut in two between them.

```omg
alloc d := charset.Decoder("EUC-JP")
d.add([0xA5, 0xC6, 0xA5])                  # "テ"
d.add([0xB9])                              # "ス"
d.end()                                    # ""
```

The name and the options are those of `decode`.

## Decoder.add

```omg
add(b: List | String): String
```

The text of the next bytes, as far as it can be told.

## Decoder.end

```omg
end(): String
```

The rest of the text. If the last character was cut off this is a ValueError, or what `replace` says.

## Reader

```omg
charset.Reader(source: String | List | Int | Dict, name: String := "UTF-8", options: Dict := {})
```

A file or connection in another character set, read as if it were UTF-8. It has `read(most)` and `close()`, so everything that
reads from such an object can stand behind it: `io.Reader` for lines, `csv.Reader` for tables.

```omg
import "std/io" as io
alloc lines := io.Reader(charset.Reader([71, 114, 252, 223, 101, 10, 252], "latin1"))
lines.line()                               # "Grüße"
lines.line()                               # "ü"

alloc table := csv.Reader(charset.Reader("prices.csv", "windows-1252"), {delim: ";"})
```

`source` is what `io.Reader` takes: a path, bytes, a handle or an object with `read(most)`. The name and the options are those of
`decode`; what is wrong in the bytes is an error when they are read.

## Reader.read

```omg
read(most: Int := 65536): Bytes
```

Text in UTF-8, at least one byte and at most `most`; none at the end. A character may be cut in two between two calls.

## Reader.close

```omg
close()
```

Closes the source. Closing twice is fine.

## encode

```omg
charset.encode(text: String, name: String := "UTF-8", options: Dict := {}): Bytes
```

The bytes that stand for a text in a character set. A character that the set does not have is a ValueError that names it.

```omg
charset.encode("é", "latin1")                          # [233]
charset.encode("5 €", "latin1")                        # ValueError
```

The Japanese sets have `〜`, `−`, `¢` and four other signs only once where Unicode has two that look alike: both are written.
Of Big5 the characters that Hong Kong added are read, and only those that browsers write are written.

| Option | Usually | What it says |
| --- | --- | --- |
| `replace` | `none` | the text that is written for each character that the set does not have |
| `mark` | `false` | whether the bytes begin with the mark of UTF-8, UTF-16 or UTF-32. Excel reads a CSV file as UTF-8 only when it is there. `"UTF-16"` and `"UTF-32"` without LE or BE always write one |

```omg
charset.encode("5 €", "latin1", {replace: "EUR"})      # [53, 32, 69, 85, 82]
charset.encode("5 €", "windows-1252")                  # [53, 32, 128]
charset.encode("a;b", "UTF-8", {mark: true})           # [239, 187, 191, 97, 59, 98]
```

## guess

```omg
charset.guess(b: List | String, options: Dict := {}): String
```

In which character set these bytes most likely are. It is sure when there is a mark, or when the text is UTF-8, which nothing else
is by accident. Otherwise it is a guess: it reads the text in every set and asks how well the letters fit the languages that the set
was made for. A few words are enough for most alphabets; for a single accent in an English text it says `"WINDOWS-1252"`.

```omg
charset.guess("Grüße")                                             # "UTF-8"
charset.guess(charset.encode("Привет, как дела?", "koi8-r"))       # "KOI8-U"
charset.guess(charset.encode("Žluťoučký kůň", "windows-1250"))     # "WINDOWS-1250"
```

| Option | Usually | What it says |
| --- | --- | --- |
| `language` | `""` | the language that the text is probably in, as `"cs"` or `"cs_CZ"`. It decides when two sets are about as likely |
| `dos` | `false` | whether it is from DOS or an old archive: names of files in a ZIP, for example |

It never says that something is no text at all.

## name_of

```omg
charset.name_of(label: String): String?
```

The name that this module has for a set, or `none` for one that is not known.

```omg
charset.name_of("latin1")                  # "ISO-8859-1"
charset.name_of("x-sjis")                  # "SHIFT_JIS"
charset.name_of("klingon")                 # none
```

## names

```omg
charset.names(): [String]
```

The names of all sets that are known.

```omg
"KOI8-R" in charset.names()                # true
```
