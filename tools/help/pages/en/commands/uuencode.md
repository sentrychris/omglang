# uuencode, uudecode

Writes any file as letters, for old mails and programs, and turns that back.

    uuencode [-m] [FILE] NAME
    uudecode [OPTIONS] [FILE]...

NAME is what the file is to be called when it is turned back.

- `-m`: with `uuencode`, in the newer form, as [base64](base64.md) has it
- `-o FILE`: with `uudecode`, another name; `-` is standard output
- `-c`: with `uudecode`, the same as `-o -`
