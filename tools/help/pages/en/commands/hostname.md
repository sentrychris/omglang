# hostname

Says the name of this computer, or gives it another one.

    hostname [-s]
    hostname NAME

- `-s`: only what is before the first dot

Only root can change the name: `admin hostname kitchen`. It counts at once,
and it is written to `/etc/hostname`, where the computer finds it when it
starts. Others on the network find it as `kitchen.local` a few seconds later
([namesd](namesd.md)). A name has letters, digits and hyphens; dots may
stand between its parts.

In a window: Settings, "This computer".
