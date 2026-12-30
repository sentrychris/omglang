# 121. Texts that are not UTF-8 are read by std/charset, and nothing is guessed unasked

2026-12-29. Accepted.

## Context

A String in OMG is UTF-8. Mails, web pages, tables from Excel, old databases and archives are often written in another character set. `bytes_to_string` takes such bytes
without a word, and the mistake is seen much later, as a broken letter on a bill. The repository has readers for them already, in `tools/lib`, for its own programs only.

## Decision

`std/charset` reads and writes 61 character sets with one name for each and every usual other name for it.

- **`decode(bytes, name)` and `encode(text, name)` are strict.** What means nothing is a ValueError that says which byte or character it was. The option `replace` puts a text
  there instead, and the program says which one.
- **`text(bytes, label)` never fails.** It is for what strangers send: mails, pages, archives. A mark counts first, then the label, read as browsers read it (`iso-8859-1`
  means `windows-1252`), and only then a guess.
- **`guess(bytes)` guesses, and nothing else does** but `text` without a label that holds. The guess looks at letters and how well they fit languages, not only at which bytes are allowed.
- **`Decoder`** takes pieces, and **`Reader`** stands between a file and what reads UTF-8 from it: `csv.Reader(charset.Reader("prices.csv", "windows-1252"))`. So the modules for files and
  tables need no option for this, and programs that have only UTF-8 do not carry the tables.
- The tables are those of the WHATWG's Encoding Standard, which browsers follow, for the sets that it has, and those of glibc's `iconv` for the others, such as DOS's. A name that
  means two things (`gb2312`, `ks_c_5601-1987`) is the larger set, which contains the smaller.

## Why not something else

- **The system's `iconv` or `MultiByteToWideChar`.** They differ in what they know, how they write it and what they do with mistakes, and JavaScript has neither.
- **`errors="ignore"`,** as in Python. A character that is silently left out has been used to get a forbidden word past a check. `replace: ""` says it openly.
- **A parameter `encoding` for `read_file` and all that opens files.** It would carry the tables into every program. `charset.decode(read_bytes(path), "cp850")` is as short.
- **UTF-7 and EBCDIC.** Browsers dropped UTF-7 because pages were attacked with it, and mails of today do not use it. EBCDIC can be added when somebody asks.

## Consequences

- The tables are 250 KB of source: a program that imports `std/charset` takes about 50 ms longer to compile, and once it is built, none. They are unpacked at the first use of a set.
- `text` can be wrong when a stranger gives no label: three letters are not enough to tell Polish from Czech. Who knows better says so.
