# sync

Waits until everything that was written is on the disk.

    sync
    sync [OPTION] FILE...

What programs write goes to the disk a little later. After `sync` it survives
when the power goes out at the next moment. With names it waits only for these
files, which is quicker.

- `-d`: only what is in the files, and what is needed to find it
- `-f`: the whole disk that each file is on

You need no `sync` before you switch the computer off or eject a stick in the
desktop: both see to it themselves.

## Examples

    sync
    cp letter.txt /media/stick && sync /media/stick/letter.txt

See also [dd](dd.md), [df](df.md).
