# ssh-keygen

Makes a key that you can log in with instead of a password, and looks after keys.

    ssh-keygen
    ssh-keygen -p | -y | -l | -c [-f FILE]
    ssh-keygen -F HOST | -R HOST

Without anything it makes `~/.ssh/id_ed25519`, which is yours alone, and
`~/.ssh/id_ed25519.pub`, which others may have. It asks for a password for the first one:
with it, somebody who steals the file cannot use it.

- `-f FILE`: this file instead
- `-C COMMENT`: what the key is called; `-c` changes that of a key
- `-N PASSWORD`: the new password; `-P PASSWORD`: the old one
- `-p`: another password for a key
- `-y`: the public part of a key
- `-l`: the few letters by which people compare keys
- `-F HOST`: whether `ssh` knows this computer; `-R HOST`: forgets it, when it has a new
  key for a good reason
- `-A`: the keys of this computer, for [sshd](sshd.md)
- `-t ed25519`: the only kind that it makes
- `-q`: says nothing

Then bring the key to the other computer with [ssh-copy-id](ssh-copy-id.md).
