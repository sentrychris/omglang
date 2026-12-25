# admin

Runs one program with the rights of root, after you have typed your own
password. Without a program it starts a shell with them.

    admin [PROGRAM [ARGUMENT]...]

Whoever may do this is an administrator: the first user of a machine is
one, and the settings make others. Leave such a shell again with `exit`
when you are finished, because nothing in it asks before it breaks
something.

## Examples

    admin service restart sound
    admin nano /etc/hosts

See also [passwd](passwd.md), [service](service.md).
