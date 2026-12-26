# ssh-copy-id

Brings your key to another computer, so that you get in there without its password.

    ssh-copy-id [OPTIONS] [USER@]HOST

It asks for the password of the other computer one last time. A key that is there already
is not added again. If you have no key yet, [ssh-keygen](ssh-keygen.md) makes one.

- `-i KEYFILE`: this key
- `-n`: only says what it would do
- `-p PORT`, `-J HOST`, `-F FILE`, `-o WORD=VALUE`: as with [ssh](ssh.md)

## Example

    ssh-copy-id ada@kitchen
