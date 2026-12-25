# getconf

Says what the limits of this system are, by their names in POSIX.

    getconf NAME [PATH]
    getconf -a

Some limits, such as `NAME_MAX`, belong to a disk: they need a path on it.

- `-a`: lists everything
- `-v TEXT`: taken for the sake of scripts, and without effect

## Examples

    getconf _NPROCESSORS_ONLN
    getconf NAME_MAX /home

See also [nproc](nproc.md), [uname](uname.md).
