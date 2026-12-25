# watch

Runs a command again and again, and shows what it writes.

    watch [OPTIONS] COMMAND [ARGUMENT]...

- `-n SECONDS`: how often, 2 without it
- `-g`: ends when something has changed
- `-e`: stops when the command goes wrong
- `-t`: without the line at the top
- `-x`: starts the command itself, and no shell for it

## Examples

    watch -n 1 'ls -l downloads'
