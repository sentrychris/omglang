# comm

Compares two sorted lists: what is only in the first, only in the second,
and in both. That gives three columns.

    comm [OPTIONS] FILE FILE2

- `-1`: without the first column
- `-2`: without the second
- `-3`: without the third
- `--total`: also says how many there are of each
- `--output-delimiter=TEXT`: what to write between the columns
- `--check-order`: stops when a list is not sorted
- `--nocheck-order`: never looks whether they are
- `-z`: lines end with a zero byte

## Examples

What is in both lists, and what is only in the first:

    comm -12 one two
    comm -23 one two

See also [sort](sort.md), [join](join.md), [diff](diff.md).
