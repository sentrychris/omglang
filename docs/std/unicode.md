<!-- Made from std/unicode.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/unicode

Letters of all scripts.

```omg
import "std/unicode" as unicode

unicode.upper("Straße")                            # "STRASSE"
unicode.normalize("e\u0301") == "é"                # true
unicode.graphemes("né👨‍👩‍👧")                         # ["n", "é", "👨‍👩‍👧"]
unicode.words("It's 3.14, isn't it?")              # ["It's", "3.14", "isn't", "it"]
unicode.sort(["Zoe", "Äpfel", "apple", "Öl"])      # ["Äpfel", "apple", "Öl", "Zoe"]
unicode.strip_marks("Crème Brûlée")                # "Creme Brulee"
unicode.is_letter("ж")                             # true
unicode.width("日本")                              # 4
```

A String is a row of characters with numbers, the code points of Unicode. What people see
as one letter can be several of them, and the same letter can be written in several ways:
"é" is one character, or an e and a mark. The procs here know what Unicode says about
that. The tables are those of Unicode 17.0, and characters of a later version count as
unknown.

None of them looks at the language of a text, unless a parameter says so. What only
languages know is not here: words in Thai or Chinese, which are written without spaces,
and the places of ä in Swedish or ch in Slovak.

A program takes with it what it uses and nothing else. The tables of one part are made
when the first call needs them: in about three milliseconds for the order of texts, which
is the largest one, and in less than two for the others. On the interpreter (omg --vm)
that takes about a second for the order, and less than half of one for the others.

A byte that is not part of a character stays what it is, and counts as an unknown
character.

| | |
| --- | --- |
| [`upper`](#upper) | The text in capital letters. |
| [`lower`](#lower) | The text in small letters. |
| [`title`](#title) | The text with a capital letter at the beginning of each word, and small ones behind it. |
| [`fold`](#fold) | The text in a form for comparing it with others when capital and small letters are to be the same. |
| [`normalize`](#normalize) | The text in a normal form, so that texts which look the same and mean the same are the same: |
| [`is_normal`](#is_normal) | Whether the text has this form already. |
| [`strip_marks`](#strip_marks) | The text without the marks on its letters, for file names, addresses and simple searches. |
| [`category`](#category) | The category of a character, as the two letters that Unicode has for it. |
| [`is_letter`](#is_letter) | Whether there is something in the text and all of it is letters, of any script. |
| [`is_upper`](#is_upper) | Whether all of it is capital letters. |
| [`is_lower`](#is_lower) | Whether all of it is small letters. |
| [`is_mark`](#is_mark) | Whether all of it is marks, which stand on, below or in the letter before them. |
| [`is_number`](#is_number) | Whether all of it is numbers: digits of any script, and characters such as "½" and "Ⅷ". |
| [`is_punctuation`](#is_punctuation) | Whether all of it is punctuation. |
| [`is_symbol`](#is_symbol) | Whether all of it is symbols: of mathematics, of money, pictures and others. |
| [`is_space`](#is_space) | Whether all of it is white space: spaces of any width, tabs and the ends of lines. |
| [`digit`](#digit) | The value of a digit, 0 to 9, in any script that writes numbers with ten digits, or none for a character that is no such digit. |
| [`graphemes`](#graphemes) | The text as a list of what people see as one character, each with all that belongs to it: marks, the parts of an emoji, the two letters that make a flag, the letters of a Korean syllable. |
| [`words`](#words) | The words of a text, by the rules of Unicode's annex 29. |
| [`width`](#width) | How many cells of a terminal the text takes. |
| [`compare`](#compare) | Which of two texts comes first in a list for people: -1 for a, 1 for b, 0 when they are equal. |
| [`sort_key`](#sort_key) | A text that says where s belongs in that order: for two keys that were made with the same options, < and == say what compare() says of the texts. |
| [`sort`](#sort) | A new list with the same items in the order of compare(). |

## upper

```omg
unicode.upper(s: String, language: String := ""): String
```

The text in capital letters. It can become longer: "ß" has no capital letter that is in
use and becomes "SS". Characters without a capital letter stay what they are.

In Turkish and Azeri "i" becomes "İ": that takes the language, "tr" or "az". No other
language makes a difference.

```omg
unicode.upper("Straße 7")            # "STRASSE 7"
unicode.upper("ﬁn")                  # "FIN"
unicode.upper("izmir", "tr")         # "İZMİR"
```

## lower

```omg
unicode.lower(s: String, language: String := ""): String
```

The text in small letters. A Greek sigma at the end of a word gets the form that belongs
there. With the language "tr" or "az", "I" becomes "ı" and "İ" becomes "i".

```omg
unicode.lower("ÉTÉ")                 # "été"
unicode.lower("ΟΔΟΣ")                # "οδος"
unicode.lower("IRMAK", "tr")         # "ırmak"
```

## title

```omg
unicode.title(s: String, language: String := ""): String
```

The text with a capital letter at the beginning of each word, and small ones behind it.
Words are those of words(). One that begins with a number gets no capital letter. This is
not how English writes titles, where some words stay small.

```omg
unicode.title("o'neill's 3rd ÉTUDE") # "O'neill's 3rd Étude"
unicode.title("ǆungla")              # "ǅungla"
```

## fold

```omg
unicode.fold(s: String, language: String := ""): String
```

The text in a form for comparing it with others when capital and small letters are to be
the same. It is made for that and not for reading. Use this rather than lower(), which
leaves "ß" and "ss" apart.

```omg
unicode.fold("STRASSE") == unicode.fold("Straße")    # true
unicode.fold("ΟΔΟΣ") == unicode.fold("οδοσ")         # true
```

## normalize

```omg
unicode.normalize(s: String, form: String := "NFC"): String
```

The text in a normal form, so that texts which look the same and mean the same are the
same:

- "NFC": letters and their marks as one character where there is one. This is the usual
  form of files, web pages and databases.
- "NFD": letters and marks apart.
- "NFKC": as NFC, and characters that only look different become plain ones: "ﬁ" becomes
  "fi", "①" becomes "1", "Ａ" becomes "A". Good for searching, and it loses something:
  "2⁵" becomes "25".
- "NFKD": the same with letters and marks apart.

Any other name is a ValueError. A text can become longer, at the most 11 times as long in
bytes with NFKC and NFKD, and 3 times with the others.

```omg
unicode.normalize("e\u0301") == "\u00e9"             # true
length(unicode.normalize("한", "NFD"))               # 3
unicode.normalize("ﬁve ②", "NFKC")                   # "five 2"
unicode.normalize("a", "NFX")                        # ValueError
```

## is_normal

```omg
unicode.is_normal(s: String, form: String := "NFC"): Bool
```

Whether the text has this form already. The names are those of normalize().

```omg
unicode.is_normal("\u00e9")          # true
unicode.is_normal("\u00e9", "NFD")   # false
```

## strip_marks

```omg
unicode.strip_marks(s: String): String
```

The text without the marks on its letters, for file names, addresses and simple searches.
What is left is in the form NFC.

Only marks go. "ø", "ł" and "đ" are letters of their own and stay, as do the signs that
are part of a letter in the scripts of India and South East Asia and in Japanese. For a
reader of Swedish or Russian the result is another word: "å" and "й" become "a" and "и".

```omg
unicode.strip_marks("Ångström, naïve, Việt Nam")     # "Angstrom, naive, Viet Nam"
unicode.strip_marks("Łódź")                          # "Łodz"
```

The part of an address for a title:

```omg
alloc plain := unicode.fold(unicode.strip_marks("Crème Brûlée: 3 ways"))
list_join(unicode.words(plain), "-")                 # "creme-brulee-3-ways"
```

## category

```omg
unicode.category(c: String | Int): String
```

The category of a character, as the two letters that Unicode has for it. It is given as a
text with one character or as its number.

- Lu, Ll, Lt, Lm, Lo are letters: capital, small, a pair such as "ǅ", signs that change a
  letter, and those of scripts without capital letters.
- Mn, Mc, Me are marks: without a width, with one, and around a letter.
- Nd, Nl, No are numbers: digits, letters such as "Ⅷ", and others such as "½".
- Pc, Pd, Ps, Pe, Pi, Pf, Po are punctuation: as "_", dashes, brackets that open and that
  close, quotes at the beginning and at the end, and others.
- Sm, Sc, Sk, So are symbols: of mathematics, of money, accents alone, and others.
- Zs, Zl, Zp are spaces, and signs that end a line or a paragraph.
- Cc, Cf, Cs, Co, Cn are controls, signs that are not seen, halves of pairs in UTF-16,
  characters for private use, and unknown ones.

A text with more or less than one character, and a number that no character can have, is a
ValueError.

```omg
unicode.category("é")                # "Ll"
unicode.category("€")                # "Sc"
unicode.category(0x20)               # "Zs"
unicode.category("ab")               # ValueError
```

## is_letter

```omg
unicode.is_letter(s: String | Int): Bool
```

Whether there is something in the text and all of it is letters, of any script. Marks
behind a letter belong to it. As with all questions of this kind, a number stands for the
character that has it.

```omg
unicode.is_letter("Ж")               # true
unicode.is_letter("हिन्दी")            # true
unicode.is_letter("a1")              # false
unicode.is_letter("")                # false
```

## is_upper

```omg
unicode.is_upper(s: String | Int): Bool
```

Whether all of it is capital letters. Marks behind a letter belong to it. There are also
capital letters that are numbers or signs, as "Ⅷ" and "Ⓐ".

```omg
unicode.is_upper("É")                # true
unicode.is_upper("ß")                # false
```

## is_lower

```omg
unicode.is_lower(s: String | Int): Bool
```

Whether all of it is small letters. Marks behind a letter belong to it.

```omg
unicode.is_lower("straße")           # true
unicode.is_lower("ж")                # true
unicode.is_lower("中")               # false
```

## is_mark

```omg
unicode.is_mark(s: String | Int): Bool
```

Whether all of it is marks, which stand on, below or in the letter before them.

```omg
unicode.is_mark("\u0301")            # true
```

## is_number

```omg
unicode.is_number(s: String | Int): Bool
```

Whether all of it is numbers: digits of any script, and characters such as "½" and "Ⅷ".

```omg
unicode.is_number("٣")               # true
unicode.is_number("½")               # true
unicode.is_number("-1")              # false
```

## is_punctuation

```omg
unicode.is_punctuation(s: String | Int): Bool
```

Whether all of it is punctuation. "$", "+" and "<" are symbols.

```omg
unicode.is_punctuation("¿")          # true
unicode.is_punctuation("+")          # false
```

## is_symbol

```omg
unicode.is_symbol(s: String | Int): Bool
```

Whether all of it is symbols: of mathematics, of money, pictures and others.

```omg
unicode.is_symbol("€")               # true
unicode.is_symbol("☃")               # true
```

## is_space

```omg
unicode.is_space(s: String | Int): Bool
```

Whether all of it is white space: spaces of any width, tabs and the ends of lines.

```omg
unicode.is_space("\t\u00a0\u3000")   # true
unicode.is_space("\u200b")           # false
```

## digit

```omg
unicode.digit(c: String | Int): Int?
```

The value of a digit, 0 to 9, in any script that writes numbers with ten digits, or none
for a character that is no such digit. It is given as in category().

```omg
unicode.digit("7")                   # 7
unicode.digit("٣")                   # 3
unicode.digit("½")                   # none
```

## graphemes

```omg
unicode.graphemes(s: String): [String]
```

The text as a list of what people see as one character, each with all that belongs to it:
marks, the parts of an emoji, the two letters that make a flag, the letters of a Korean
syllable. "\r\n" is one. These are the "extended grapheme clusters" of Unicode's annex 29.

```omg
unicode.graphemes("e\u0301a")        # ["e\u0301", "a"]
length(unicode.graphemes("🇩🇪👍🏽"))    # 2
length("🇩🇪👍🏽")                       # 4
```

## words

```omg
unicode.words(s: String, all: Bool := false): [String]
```

The words of a text, by the rules of Unicode's annex 29. What has neither a letter nor a
number in it is left out: spaces, punctuation and pictures. With `all` that is there as
well, and the parts together are the text again.

Chinese characters and Japanese hiragana are words on their own, and so are the letters of
Thai, Lao, Khmer and Burmese with their marks: without a dictionary nobody can say more.

```omg
unicode.words("Don't panic: 3,5 km!")        # ["Don't", "panic", "3,5", "km"]
unicode.words("a, b", true)                  # ["a", ",", " ", "b"]
unicode.words("jean-luc@example.org")        # ["jean", "luc", "example.org"]
```

## width

```omg
unicode.width(s: String): Int
```

How many cells of a terminal the text takes. Chinese, Japanese and Korean characters and
pictures take two, marks and characters that are not seen none, and everything else one,
also those that old Chinese and Japanese terminals show with two. A picture that is put
together from several, with a colour of skin for example, counts as one, as new terminals
show it. Older ones show its parts side by side.

Controls count as nothing. So a tab does too, and of a text with several lines this is the
sum.

```omg
unicode.width("abc")                 # 3
unicode.width("日本")                # 4
unicode.width("e\u0301")             # 1
unicode.width("👨‍👩‍👧")                  # 2
```

## compare

```omg
unicode.compare(a: String, b: String, options: Dict := {}): Int
```

Which of two texts comes first in a list for people: -1 for a, 1 for b, 0 when they are
equal. The operator < puts "Z" before "a" and "é" behind "z". Here texts are compared by
their letters first, then by the marks on them, then by capital and small ones:
"a" < "A" < "á" < "b". Spaces come before punctuation, then other signs, numbers, and
letters: Latin, Greek, Cyrillic and so on. Numbers are compared digit by digit, so "10"
comes before "9".

This is the Unicode Collation Algorithm with the order that the Common Locale Data
Repository has for all languages, the one that browsers and many databases begin with.
Swedish and others have places of their own for some letters, which are not here.

Options:

- level: how much counts. 1 is only letters, 2 marks as well, 3 capital and small letters
  as well, which is usual, and 4 everything, so that only the same text is equal.
- punctuation: false leaves out spaces and punctuation, so that "co-op" and "coop" are
  equal. With level 4 they decide when nothing else does.

Another name is a ValueError.

```omg
unicode.compare("Émile", "Emma")                     # -1
unicode.compare("résumé", "resume")                  # 1
unicode.compare("RÉSUMÉ", "resume", {level: 1})      # 0
unicode.compare("co-op", "coop", {punctuation: false})   # 0
```

## sort_key

```omg
unicode.sort_key(s: String, options: Dict := {}): String
```

A text that says where s belongs in that order: for two keys that were made with the same
options, < and == say what compare() says of the texts. For a list that is sorted once,
sort() makes them. A database can keep them in a column and sort by that; they are only
good for the version of Unicode that they were made with.

A key is not for reading. It has about two or three bytes for each letter, and more for
marks and capital letters.

```omg
unicode.sort_key("Émile") < unicode.sort_key("Emma")     # true
unicode.sort_key("a") == unicode.sort_key("A", {level: 2})   # true
```

## sort

```omg
unicode.sort(items: List, options: Dict := {}): List
```

A new list with the same items in the order of compare(). Those that are equal stay in the
order they had. The options are those of compare(), and one more:

- by: a proc that gives the text of an item, when the items are not texts.

```omg
unicode.sort(["b", "Á", "a", "á"])                       # ["a", "á", "Á", "b"]
alloc people := [{name: "Émile"}, {name: "Ada"}]
unicode.sort(people, {by: proc(p) { return p.name }})    # [{name: "Ada"}, {name: "Émile"}]
```
