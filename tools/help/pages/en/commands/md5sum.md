# md5sum, sha1sum, sha224sum, sha256sum, sha384sum, sha512sum

Works out a sum of a file that no other file has: to see whether a file has
arrived as it was sent, or has changed since.

    sha256sum [OPTIONS] [FILE]...
    sha256sum -c [OPTIONS] LIST

They differ in how long the sum is and how hard it is to make another file
with the same one. **Use `sha256sum`.** `md5sum` and `sha1sum` only find
accidents: somebody who wants to deceive you gets past them.

- `-c`: reads a list that it has written before, and says which files are still
  like that
- `--tag`: writes the lines in the form of BSD, with the name of the way
- `-b`, `-t`: a `*` before the name, or none; the sum is the same
- `-z`: ends lines with a zero byte
- `--ignore-missing`: with `-c`, passes over files that are not there
- `--quiet`: with `-c`, only says what is wrong
- `--status`: with `-c`, says nothing, but ends with 1 when something is wrong
- `-w`: with `-c`, tells of lines that are none
- `--strict`: with `-c`, such lines are a mistake

## Examples

    sha256sum *.iso > SUMS
    sha256sum -c SUMS
