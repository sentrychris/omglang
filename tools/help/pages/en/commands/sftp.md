# sftp

Looks around on another computer and copies files in both directions, over [ssh](ssh.md).

    sftp [OPTIONS] [USER@]HOST[:FILE [TO]]

It has a prompt of its own. The most important commands there:

| | |
| --- | --- |
| `ls`, `cd FOLDER`, `pwd` | there |
| `lls`, `lcd FOLDER`, `lpwd` | the same here |
| `get FILE`, `put FILE` | fetch it, or bring it over; `-r` for folders |
| `rm`, `mkdir`, `rmdir`, `rename` | there |
| `help`, `bye` | all commands, and the end |

- `-b FILE`: takes the commands from a file and stops at the first that fails
- `-r`: folders with all that is in them
- `-p`: keeps the times and permissions
- `-a`: goes on where a copy was cut off
- `-P PORT`, `-i KEYFILE`, `-J HOST`, `-F FILE`, `-o WORD=VALUE`, `-l KBIT`: as with
  [scp](scp.md)
- `-q`: says less; `-v`: says what happens

## Example

    sftp ada@kitchen
