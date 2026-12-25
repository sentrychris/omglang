# paste

Puts files beside each other: the first line of each, then the second.

    paste [OPTIONS] [FILE]...

- `-d SIGNS`: what to write between them, instead of a tab; several take turns
- `-s`: each file becomes one line
- `-z`: lines end with a zero byte

## Examples

    paste -d , names numbers
    seq 10 | paste -s -d +      # 1+2+3 ... for bc

See also [join](join.md), [column](column.md), [pr](pr.md) with `-m`.
