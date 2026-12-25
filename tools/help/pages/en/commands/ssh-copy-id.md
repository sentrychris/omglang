# ssh-copy-id

Takes your key to another computer, so that it lets you in without your password there.

    ssh-copy-id [OPTIONS] [USER@]COMPUTER

It asks for your password there one last time, and adds the key to
`~/.ssh/authorized_keys` on that computer. One that is there already is not added again.
First you need a key: [ssh-keygen](ssh-keygen.md).

- `-i FILE`: this key and not `~/.ssh/id_ed25519`
- `-p PORT`: the port, if it is not 22
- `-J COMPUTER`: by way of another computer
- `-F FILE`, `-o WORD=VALUE`: as with [ssh](ssh.md)
- `-n`: shows what would be added, and does nothing

`-f` and `-s` are taken and change nothing.

## Example

    ssh-copy-id ada@kitchen
