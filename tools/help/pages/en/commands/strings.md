# strings

Shows the texts that are in any file, such as a program.

    strings [OPTIONS] [FILE]...

- `-n LENGTH`: only those that are at least so long, 4 without it
- `-t BASE`: also where each is, in base `d`, `x` or `o`
- `-f`: with the name of the file
- `-a`: looks through all of the file, as without it
- `-o`: the same as `-t o`

See also [file](file.md), [hex](hex.md).
