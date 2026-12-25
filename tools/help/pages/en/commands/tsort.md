# tsort

Puts things in an order in which each comes after those it needs.

    tsort [FILE]

It reads pairs of words: the first has to come before the second.

## Examples

    printf '%s\n' 'socks shoes' 'trousers shoes' 'trousers belt' | tsort
