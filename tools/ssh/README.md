# SSH

Log in to other computers, copy files, and let others in. The words, files and options are
those of OpenSSH, so what people know and what they have in `~/.ssh` works here too.

| Program | What it does |
| ------- | ------------ |
| `ssh` | a shell or a command on another computer, forwarded ports |
| `scp` | copies files to it, from it, or between two others |
| `sftp` | looks around over there and copies, with commands or from a file |
| `ssh-keygen` | makes keys, changes their passwords, looks after `known_hosts`, signs files and checks signatures |
| `ssh-copy-id` | puts a key on another computer |
| `sshd` | lets others in; a service that is off until somebody turns it on |
| `sftp-server` | the files for `scp` and `sftp`; `sshd` starts it |

```sh
ssh-keygen                              # a key of your own, with a password
ssh-copy-id ada@kitchen                 # from now on the key opens kitchen
ssh ada@kitchen                         # a shell there
ssh ada@kitchen 'df -h'                 # one command
scp -r photos ada@kitchen:              # a directory to there
ssh -L 8080:localhost:80 ada@kitchen    # its web server at port 8080 here
```

The first time, `ssh` shows the key of the other computer and asks whether it is right.
After that it only takes this one. A computer that has another key than before is refused.

## Letting others in

On OMG OS, as root:

```sh
service on sshd                         # from now on, also after a restart
firewall allow tcp 22                   # the firewall lets nobody in by itself
ssh-keygen -l -f /etc/ssh/ssh_host_ed25519_key.pub      # what others should see the first time
```

`service off sshd` turns it off again. Whoever is in stays in.

Who gets in:

- with a key that is in `~/.ssh/authorized_keys`. The file, and every directory from it up
  to the home, must belong to the user or root and be written by nobody else;
- with the password of the desktop. A user without a password is not let in with one;
- root only with a key.

The settings are in `/etc/ssh/sshd_config`. There is no such file at first, and then these
count:

| Word | Without it | |
| ---- | ---------- | --- |
| `Port`, `ListenAddress`, `HostKey` | 22, all, `/etc/ssh/ssh_host_ed25519_key` | may be there several times; the first start makes the key |
| `PasswordAuthentication`, `PubkeyAuthentication` | yes | |
| `PermitRootLogin` | `prohibit-password` | or `yes`, `no` |
| `AllowUsers`, `DenyUsers`, `AllowGroups`, `DenyGroups` | everybody | names, with `*` and `?`, without `@` and a computer; all lines count together |
| `AuthorizedKeysFile`, `StrictModes` | `.ssh/authorized_keys`, yes | `%u`, `%h` and `%U` are the user |
| `AllowTcpForwarding`, `GatewayPorts` | yes, no | |
| `MaxAuthTries`, `LoginGraceTime`, `MaxStartups` | 6, 60 s, 10 | of those who are not in yet, one address may have half; when all places are taken, the address with the most gives one away |
| `PerSourcePenalties` | yes | 5 seconds for each wrong password; with more than 15 left an address is not heard |
| `ClientAliveInterval` | 300 s | three times without an answer end a connection |
| `Banner`, `ForceCommand`, `Subsystem` | none, none, `sftp internal-sftp` | |

A word that is not in this list stops the service with a message, so that nobody relies on
something that is not done. `sshd -t` only looks at the settings.

In front of a key in `authorized_keys` there may be `restrict`, `command="..."`,
`from="..."`, `expiry-time="..."`, `no-pty`, `pty`, `no-port-forwarding` and
`port-forwarding`. With any other word there the key does not count. `from` has addresses,
patterns of them and networks (`10.0.0.0/8`), also with a `!` in front, but no names of
computers.

What happens is in `/var/log/sshd.log`: who came from where with which key, and who was not
let in.

## What it speaks

| | |
| --- | --- |
| agreeing on keys | `mlkem768x25519-sha256`, `curve25519-sha256`, `ecdh-sha2-nistp256`, `-nistp384`, `-nistp521` |
| ciphers | `chacha20-poly1305@openssh.com`, `aes256-gcm`, `aes128-gcm`, `aes256-ctr`, `aes192-ctr`, `aes128-ctr` |
| sums for the last three | `hmac-sha2-256` and `-512`, best with `-etm` |
| keys of our own | Ed25519 |
| keys of others | also ECDSA, and RSA from 2048 bits on |

A connection without strict order of its first messages is still possible with old
programs; with all others nobody can take away messages from its beginning (Terrapin,
CVE-2023-48795). New keys are made after 1 GB or an hour.

## How it is built

`lib/link.omg` is the protocol without a network: bytes in, bytes and messages out, for both
sides. So a test can put somebody in between. `lib/channels.omg` has many streams in one
connection, `lib/session.omg` joins them to sockets, pipes and terminals. On top are
`client.omg` and `forward.omg` for `ssh`, `sftp.omg` and `copying.omg` for files, and
`server.omg` for `sshd`.

`sshd` has a process for each connection. It keeps root's rights, because it has to start
programs as the user; everything that it starts runs as the user, also `sftp-server` and
the helper that makes forwarded connections. OpenSSH in addition reads the messages of
strangers in a process without rights. Here the language does that part: a message can end
its own process, but not write into its memory.

The curves for Ed25519 and X25519 are in [`tools/lib/curve25519.omg`](../lib/curve25519.omg),
ML-KEM is in [`tools/lib/mlkem.omg`](../lib/mlkem.omg). The first way of agreeing on keys
uses both, so that somebody who records a connection today and has a quantum computer one
day still cannot read it. OpenSSH has it from version 9.9 on, and warns from 10.1 on when a
server has nothing of the kind.
In their source nothing that is done or looked up depends on a secret; whether that is true
for the finished program on every processor, nobody has measured.

## Limits

- **No outsider has reviewed the cryptography.** The numbers of the RFCs come out right and
  OpenSSH understands it, which does not show that it has no weakness.
- `ssh-keygen -Y` writes the same bytes as OpenSSH 9.6 and took the same decisions in 40 calls
  made to fail. It says in words of its own why something is refused, and `-U` (a key that is
  with an agent) is not there.
- Tried against OpenSSH 9.6 and 10.6, Dropbear 2022.83, PuTTY 0.81, TinySSH and asyncssh 2.25
  on Linux, and inside OMG OS in QEMU. Not tried: routers and switches, slow or lossy
  networks, real hardware.
- Not there: an agent for keys (`ssh-agent`, `-A`), certificates, keys on security sticks,
  forwarding of X11 and local sockets, one connection for several programs
  (`ControlMaster`), `Match` in `sshd_config`, compression, and `scp`'s old protocol.
- RSA and ECDSA keys of your own cannot be used to log in from here, nor to sign files.
  Signatures that others have made with them are checked.
- Signatures, the server's and yours, are Ed25519, RSA or ECDSA: they would not hold against
  a quantum computer, which can only matter once there is one.
- About 35 MB/s on a computer where OpenSSH does more than 100.

## Tests

`tests/run.sh ssh` has the parts by themselves, the programs against each other and against
OpenSSH, and callers who mean no good. `tests/run.sh os-ssh` logs in to a machine in QEMU
that runs OMG OS, and from there back, with passwords and with other users.
