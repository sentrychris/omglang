# seq

Counts.

    seq [OPTIONS] [FIRST [STEP]] LAST

- `-s TEXT`: writes this between the numbers, not a new line
- `-w`: zeros at the beginning, so that all are as wide
- `-f FORMAT`: in this form, such as `file%03g`

It counts exactly: `seq 0 0.1 1` ends with 1.0. With `inf` it never ends.

## Examples

    for n in $(seq -w 1 12); do mkdir "month-$n"; done
