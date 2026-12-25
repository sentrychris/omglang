# stat

Says all that is known of a file: its size, its rights, whose it is and when
it was read and changed.

    stat [OPTIONS] FILE...

- `-c FORMAT`: only this: `%n` the name, `%s` the size, `%a` the rights as a
  number, `%U` the user, `%y` when it was changed, `%i` its number
- `--printf=FORMAT`: the same, with `\n` where a new line is to begin
- `-L`: what a link leads to
- `-f`: about the disk that it is on
- `-t`: in one line

## Examples

    stat -c '%a %n' *
