# chown, chgrp

Gives files to another user or another group. Only root may give them away.

    chown [OPTIONS] USER[:GROUP] FILE...
    chgrp [OPTIONS] GROUP FILE...

`USER:` with nothing behind it takes the group that this user has, and
`:GROUP` changes only the group. Numbers work as well as names.

- `-R`: also everything in the folders
- `-h`: changes a link itself, and not what it leads to
- `-H`: with `-R`, goes through a link to a folder that was named
- `-L`: with `-R`, goes through all links to folders
- `-P`: with `-R`, goes through no links, as without it
- `-v`: says what it does with every file
- `-c`: says only what it has changed
- `-f`: says nothing when it does not work
- `--from=USER:GROUP`: only files that belong to these
- `--reference=FILE`: whom this file belongs to

## Examples

    admin chown -R ada:ada /home/ada

See also [chmod](chmod.md), [id](id.md).
