# readlink, realpath

`readlink` says where a link leads, and `realpath` where a path ends when all
links on the way have been followed.

    readlink [OPTIONS] FILE...
    realpath [OPTIONS] PATH...

- `-f`: with `readlink`, the same as `realpath`: the whole path, without links;
  only its last part may be missing
- `-e`: everything has to be there
- `-m`: nothing has to be there
- `-n`: with `readlink`, no new line at the end
- `-s`: with `realpath`, does not follow links, and only takes `.` and `..` away
- `-z`: ends each with a zero byte

See also [ln](ln.md), [basename](basename.md).
