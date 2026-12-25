# sftp

Looks around on another computer, and copies files with it.

    sftp [OPTIONS] [USER@]COMPUTER[:FILE [TO]]

It asks for one command after the other. With a file behind the computer it fetches that
one, and goes.

- `cd`, `pwd`, `ls`: go somewhere, where that is, and what is there
- `lcd`, `lpwd`, `lls`: the same on this computer
- `get FILE`: brings it here; `get -r` a directory, `get -a` goes on with a part
- `put FILE`: takes it there, with the same letters
- `mkdir`, `rmdir`, `rm`, `rename`, `ln`, `chmod`, `df`: as in a shell, but over there
- `help`: all of them; `exit`: the end

The options:

- `-b FILE`: takes the commands from a file, `-` from what it reads, and stops at the first
  that fails
- `-r`, `-p`, `-a`: as if they stood behind every `get` and `put`; `-p` keeps the times
- `-P PORT`: the port, if it is not 22
- `-i FILE`: with this key
- `-J COMPUTER`: by way of another computer
- `-l KBIT`: at most so many kilobits a second
- `-F FILE`, `-o WORD=VALUE`, `-c CIPHERS`: as with [ssh](ssh.md)
- `-q`: does not show how far it is; `-v`: tells what it does

`-f`, `-N`, `-C`, `-B`, `-R`, `-D`, `-S`, `-s`, `-4` and `-6` are taken and change nothing.

[scp](scp.md) is shorter for a single file. As a folder like those of this computer:
[omg-folder](omg-folder.md).
