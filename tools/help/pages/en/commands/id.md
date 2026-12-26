# id, whoami, groups, logname

Says who you are: your user, your groups and their numbers.

    id [OPTIONS] [USER]
    whoami
    groups [USER]
    logname

`whoami` says whose rights a program has now, and `logname` who has logged in:
they differ after [admin](admin.md).

- `-u`: only the number of the user
- `-g`: only that of the first group
- `-G`: those of all groups
- `-n`: names in place of numbers

See also [who](who.md), [chown](chown.md).
