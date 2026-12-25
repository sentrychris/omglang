# cksum

A sum of all bytes of a file. When two files have the same one, they are
the same, and when it has changed, so has the file.

    cksum [OPTIONS] [FILE]...
    cksum -c [OPTIONS] LIST

Without `-a` it is the short sum of POSIX, which finds accidents. It does
not protect from somebody who wants to deceive you: for that use sha256.

- `-a NAME`: another way: `bsd`, `sysv`, `md5`, `sha1`, `sha224`, `sha256`,
  `sha384` or `sha512`
- `-c`: reads a list that it has written before, and looks whether the files
  are still like that
- `--untagged`: writes the list as `sha256sum` does
- `-z`: ends lines with a zero byte
- `--ignore-missing`: with `-c`, passes over files that are not there
- `--quiet`: with `-c`, only says what is wrong
- `--status`: with `-c`, says nothing, but ends with 1 when something is wrong
- `-w`: with `-c`, tells of lines that are none
- `--strict`: with `-c`, such lines are a mistake

See also [sha256sum](md5sum.md).
