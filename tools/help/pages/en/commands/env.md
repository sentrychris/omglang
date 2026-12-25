# env

Starts a program with other variables around it, or lists those that there
are.

    env [OPTIONS] [NAME=VALUE]... [PROGRAM [ARGUMENT]...]

- `-i`: without any but those that are given here
- `-u NAME`: without this one
- `-C FOLDER`: starts it in this folder
- `-S TEXT`: takes a text apart into words, for the first line of a script
- `-v`: says what it does
- `-0`: ends each line of the list with a zero byte

## Examples

    env LANG=C sort names
    env -i PATH=/bin sh

See also [printenv](printenv.md).
