# join

Puts the lines of two sorted lists together that begin with the same field.

    join [OPTIONS] FILE FILE2

- `-1 FIELD`, `-2 FIELD`: which field of each it goes by, the first without it
- `-j FIELD`: this one in both
- `-t SIGN`: what separates the fields, instead of blanks
- `-o FORMAT`: which fields to write, such as `1.1,2.3,0`
- `-a FILE`: also the lines of file 1 or 2 that have no partner
- `-v FILE`: only those
- `-e TEXT`: what to write for a field that is not there
- `-i`: capital and small letters are the same
- `--header`: the first line of each has the names of the fields
- `--check-order`: stops when a list is not sorted
- `--nocheck-order`: never looks whether they are
- `-z`: lines end with a zero byte

See also [sort](sort.md), [comm](comm.md), [paste](paste.md).
