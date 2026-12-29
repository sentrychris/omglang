# git

Keeps every version of the files in a folder, and shares them with others.

    git [OPTIONS] COMMAND [ARGUMENTS]...

A folder whose versions are kept is a repository. Each version is a commit,
with a message that says what was changed, and by whom.

    git init                    # keep versions of this folder from now on
    git add letter.txt          # this file belongs into the next commit
    git commit -m "A letter"    # keep it
    git log                     # which commits there are
    git diff                    # what has changed since

The first time, git asks who you are:

    git config --global user.name "Ada"
    git config --global user.email ada@example.org

To work on something that others keep:

    git clone https://example.org/project.git
    git pull                    # get what is new
    git push                    # give them your commits

A branch is a line of commits with a name. `git switch -c idea` begins one,
`git switch main` goes back, and `git merge idea` brings its commits over. When
two people have changed the same lines, git marks the place in the file with
`<<<<<<<` and `>>>>>>>`: put it right, then `git add` the file and `git commit`.

To take something back:

- `git restore FILE` throws away what you changed in a file since the last
  `git add`
- `git restore --staged FILE` takes a file out of the next commit again
- `git revert COMMIT` makes a new commit that undoes an old one
- `git reflog` shows where you have been: a commit that seems lost is there
  for some weeks

`git help -a` lists all commands, and `git COMMAND -h` the options of one.

- `-C DIR`: does the work in this folder
- `-c NAME=VALUE`: a setting for this one time
- `-p`, `--paginate`: shows the output with `less`
- `-P`, `--no-pager`: prints it without
- `--bare`: this folder is a repository without files to work on
- `--git-dir=DIR`: the repository is here, not in `.git`
- `--work-tree=DIR`: the files are here
- `-v`, `--version`: says which version this is
- `-h`, `--help`: says how it is used

Settings are in `~/.gitconfig` and in `.git/config` of each repository. In
`.gitignore` are the names of files that are not to be kept.

A signature shows that a commit or a tag is from you. With the key that you log in with
([ssh-keygen](ssh-keygen.md) makes one):

    git config --global gpg.format ssh
    git config --global user.signingKey ~/.ssh/id_ed25519.pub
    git commit -S -m "Signed"       # or for all: git config --global commit.gpgSign true
    git tag -s v1 -m "The first"

To check those of others, write a line for each of them into a file, with their address and
their public key, and say where it is:

    git config --global gpg.ssh.allowedSignersFile ~/.ssh/signers
    git log --show-signature
    git verify-tag v1

Without `gpg.format` the program `gpg` signs and checks.

Who may log in to this computer with [ssh](ssh.md) can get a repository from it, and send
to it when it was made with `--bare`:

    git init --bare notes.git                 # here
    git clone ada@office.local:notes.git      # on another computer

[git-shell](git-shell.md) is for people who may do that and nothing else, and
[git-daemon](git-daemon.md) gives repositories to everybody in the network.

See also [diff](diff.md), [patch](patch.md) and [vi](vi.md), which git opens for a
message when you give none.
