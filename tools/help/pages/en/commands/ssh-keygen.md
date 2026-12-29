# ssh-keygen

Makes a key that you can log in with instead of a password, and looks after keys.

    ssh-keygen
    ssh-keygen -p | -y | -l | -c [-f FILE]
    ssh-keygen -F HOST | -R HOST
    ssh-keygen -Y sign -f KEY -n PURPOSE FILE
    ssh-keygen -Y verify -f SIGNERS -I NAME -n PURPOSE -s SIGNATURE < FILE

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

## Signing files

A signature shows that a file is from you and that nobody has changed it.

    ssh-keygen -Y sign -f ~/.ssh/id_ed25519 -n file letter.txt

writes `letter.txt.sig`. The word behind `-n` says what the signature is for, so that nobody can
use it for something else: `file` for files, `git` for commits. Whoever gets both files needs your
public key in a list, one line for each person, with a name, a blank and the key:

    ada@example.org ssh-ed25519 AAAAC3...

    ssh-keygen -Y verify -f signers -I ada@example.org -n file -s letter.txt.sig < letter.txt

- `-Y sign`: writes a signature; `-` in place of the file takes the input and prints it
- `-Y verify`: whether it is from this person and fits
- `-Y find-principals -f SIGNERS -s SIGNATURE`: whose signature it is
- `-Y match-principals -f SIGNERS -I NAME`: which lines are about this person
- `-Y check-novalidate -n PURPOSE -s SIGNATURE`: whether it fits, whoever it is from
- `-r REVOKED`: a list of keys that do not count any more
- `-O hashalg=sha256`: signs with SHA-256 in place of SHA-512; `-O verify-time=20301231`: as if it
  were that day; `-O print-pubkey`: shows the key too

A line in the list can also say `namespaces="git"`, `valid-after="20260101"` or
`valid-before="20270101"` between the name and the key. Signatures with RSA and ECDSA keys are
checked, but only Ed25519 keys sign.

[git](git.md) uses this for commits and tags.
