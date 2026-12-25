# expr

Works out one sum, or takes a part of a text, for scripts.

    expr EXPRESSION

Every number and sign is a word of its own: `+`, `-`, `*`, `/`, `%`, `<`, `<=`,
`=`, `!=`, `>=`, `>`, `&`, `|` and `( )`. Most of them mean something to the
shell and need a `\` before them.

- `TEXT : EXPRESSION`: how many letters the expression fits from the beginning
  on, or what is in its `\(` `\)`
- `match TEXT EXPRESSION`: the same
- `substr TEXT PLACE LENGTH`: a part, where the first letter is 1
- `index TEXT LETTERS`: where the first of these letters is
- `length TEXT`: how long it is

It ends with 1 when the answer is 0 or empty.

## Examples

    expr 6 \* 7
    expr report.txt : '\(.*\)\.'

The shell can do that itself: `$((6 * 7))` and `${name%.*}`. See also
[bc](bc.md).
