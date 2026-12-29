# git-shell, git-upload-pack, git-receive-pack, git-upload-archive

`git-shell` is a shell for people who may use [git](git.md) on this computer and nothing
else.

    git-shell -c COMMAND

Write `/bin/git-shell` at the end of their line in `/etc/passwd`. With [ssh](ssh.md) they
can then get repositories and send to them, and every other command is refused. Programs
that you put into the folder `git-shell-commands` in their folder can be used as well. With
one of the name `help` or `no-interactive-login` there, that is what somebody sees who logs
in.

The other three do the work. Git on another computer starts them here through ssh:

- `git-upload-pack` gives a repository away, for `git clone` and `git fetch`
- `git-receive-pack` takes what `git push` sends
- `git-upload-archive` answers `git archive --remote`

See also [git-daemon](git-daemon.md) and [sshd](sshd.md).
