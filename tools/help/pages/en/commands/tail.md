# tail

Shows the end of a text, ten lines without an option.

    tail [OPTIONS] [FILE]...

- `-n LINES`: so many lines; `-n +5` all from the fifth on; `-5` is short for
  `-n 5`
- `-c BYTES`: so many bytes
- `-f`: goes on, and shows what is written to it, until Ctrl+C
- `-F`: the same, also when the file is replaced by a new one, as logs are
- `-s SECONDS`: how often it looks
- `--pid=NUMBER`: ends when this program does
- `--retry`: waits for a file that is not there yet
- `-q`: never writes the names of the files; `-v` always
- `-z`: lines end with a zero byte

## Examples

    tail -f /var/log/network.log

See also [head](head.md), [less](less.md).
