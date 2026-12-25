# rm

Removes files, and with `-r` folders with all that is in them. **They are gone:
there is no wastebasket in the terminal.**

    rm [OPTIONS] FILE...

- `-r`: folders too, with all that is in them
- `-i`: asks before each
- `-f`: does not complain when there is no such file
- `-d`: also folders in which nothing is
- `-v`: says what it removes
- `-R`: the same as `-r`

It refuses to remove `/`, and the folder you are in. The program Files on the
desktop moves things into a wastebasket, from which they can be taken back.

See also [rmdir](rmdir.md).
