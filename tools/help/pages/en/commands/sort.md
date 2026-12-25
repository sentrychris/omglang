# sort

Puts lines in order.

    sort [OPTIONS] [FILE]...

- `-n`: by the number at the beginning; `-g` also those like `1e6`
- `-h`: by sizes, such as `2K` and `1G`
- `-V`: by versions: `file-9` before `file-10`
- `-M`: by the names of months
- `-R`: by chance, the same lines together
- `-r`: the other way around
- `-u`: each line once
- `-k FROM,TO`: goes by these fields; `-k 2,2n` by the second as a number
- `-t SIGN`: what separates the fields, instead of blanks
- `-f`: capital and small letters are the same
- `-b`: blanks at the beginning do not count
- `-d`: only letters, digits and blanks count
- `-i`: signs that cannot be seen do not count
- `-s`: leaves lines that are the same to it in their order
- `-o FILE`: writes into this file, which may be the one it reads
- `-c`: only looks whether they are in order, and says where not; `-C` says
  nothing
- `-m`: the files are in order already, and only have to be put together
- `-z`: lines end with a zero byte
- `--files0-from=FILE`: takes the names from a file, with zero bytes between
- `-S SIZE`, `-T FOLDER`: without effect, as all of it is in memory

## Examples

    sort -u names
    sort -t : -k 3n /etc/passwd
    du -sh * | sort -rh | head

See also [uniq](uniq.md), [shuf](shuf.md), [comm](comm.md).
