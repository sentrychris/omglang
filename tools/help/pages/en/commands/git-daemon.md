# git-daemon

Gives [git](git.md) repositories to everybody who can reach this computer.

    git daemon [OPTIONS] [DIR]...

It asks for no password and hides nothing on the way, so it is for what everybody may read.
Nobody can change anything unless you say so, and only those repositories can be had that
have a file `git-daemon-export-ok` in them:

    touch notes.git/git-daemon-export-ok
    git daemon --base-path=$HOME --verbose
    admin firewall allow tcp 9418 from network

On another computer:

    git clone git://office.local/notes.git

With one `DIR` or more only what is in these folders can be had.

- `--base-path=DIR`: addresses begin in this folder
- `--export-all`: all repositories, also those without that file
- `--user-path=DIR`: `git://office.local/~ada/a.git` is `DIR/a.git` in Ada's folder
- `--enable=receive-pack`: everybody may send to them and change them
- `--access-hook=PROGRAM`: asks this program each time; when it fails, the answer is no
- `--listen=ADDRESS`: only at this address of the computer
- `--port=N`: another port than 9418
- `--user=NAME`, `--group=NAME`: answers with the rights of this user
- `--timeout=N`: ends a connection that does nothing for so many seconds
- `--init-timeout=N`: the same until it has said what it wants, 60 if you say nothing
- `--max-connections=N`: so many at the same time, 32 if you say nothing; 0 is no limit
- `--detach`: goes on in the background
- `--pid-file=FILE`: writes its number there, for `kill`
- `--verbose`: tells about each connection
- `--informative-errors`: tells others why they get nothing

In a repository the setting `daemon.receivepack` or `daemon.uploadpack` says it for this one
alone:

    git -C notes.git config daemon.receivepack true

To send with a password use [ssh](ssh.md). See also [firewall](firewall.md) and
[git-shell](git-shell.md).
