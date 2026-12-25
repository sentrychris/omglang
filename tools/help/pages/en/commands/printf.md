# printf

Writes texts and numbers in a form that you say.

    printf FORMAT [WORD]...

In the format `%s` is a text, `%d` a whole number, `%f` one with a point, `%x`
one in base 16 and `%%` the sign itself; `\n` begins a new line. Between the `%`
and the letter can stand how wide it is to be: `%5d`, `%-10s` at the left,
`%05.2f` with zeros and two places. When more words come than the format has
use for, it begins again.

## Examples

    printf '%-10s %6.2f\n' Tea 2.5 Coffee 3
    printf '%03d\n' 7
