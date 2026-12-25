# rmdir

Removes folders in which nothing is.

    rmdir [OPTIONS] FOLDER...

- `-p`: also those above it, when nothing else is in them: `rmdir -p a/b/c`
- `--ignore-fail-on-non-empty`: does not complain when something is in one
- `-v`: says what it removes
- `-i`, `--ignore-fail-on-non-empty`: says nothing about folders that are not
  empty

See also [rm](rm.md).
