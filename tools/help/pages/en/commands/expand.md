# expand, unexpand

`expand` writes blanks in place of tabs, so that everything stands where it
did, and `unexpand` tabs in place of blanks.

    expand [OPTIONS] [FILE]...
    unexpand [OPTIONS] [FILE]...

- `-t N`: a tab leads to the next N columns, 8 without it. `-t 2,8,20` says
  each place, and `-t 4,/8` that it goes on with every 8
- `-i`: with `expand`, only tabs at the beginning of a line
- `-a`: with `unexpand`, all blanks, not only those at the beginning
- `--first-only`: with `unexpand`, only those at the beginning, also with `-t`
