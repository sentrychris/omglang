# The tests of the input methods

`tests/typing.sh` builds and runs `typing_test.omg`: it types on each
method of [`tools/typing/`](../../tools/typing/README.md) alone, then in
fields, an area and a terminal of the toolkit, without a window. After
every step the whole window is compared with one that is drawn anew, and
keys at random must come to an end. The desktop as a whole is in the script
`typing` of the suite `desktop-shell`, and pages in the suite `browser`.

| File | What it is | Where it came from |
| ---- | ---------- | ------------------ |
| `hangul.txt` | 400 rows of keys, and what they write in Korean | made at random, and typed into libhangul 0.1 (`hangul_ic_process`), the library that Linux desktops use |
| `vietnamese.txt` | 525 rows of keys, and what they write in Vietnamese | words of the dictionary hunspell-vi with their keys in three orders, some taken back, and keys at random, typed into the engine of ibus-unikey 0.7.0 beta 1, which most people there know; rows where ours does better are in the test |
| `pinyin.txt` | letters, how they are cut into syllables, and the first text | written by hand; what the words of today give, and right |
| `zhuyin.txt` | keys, the signs of zhuyin on them, and the text | the same |
| `kana.txt` | the sound of Japanese texts, and the parts that they become | the same |
| `measure.omg`, `samples.py` | how often the first text is right | see the top of each. Not part of the suite: the texts are other people's, and are fetched |

After new words from `make_pinyin.omg`, `make_zhuyin.omg` or `make_kana.omg`,
measure before and after, and put the numbers into the
[guide](../../tools/typing/README.md#how-often-is-it-right).
