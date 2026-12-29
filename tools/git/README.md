# git

git, written in OMG: 121 commands, which read and write the same repositories
as the git that everybody uses and print the same for the same questions. It
is one program, `git`, in [`tools/unix`](../unix/README.md). How it is used is in
the help: [git](../help/pages/en/commands/git.md), `git help -a` for all commands and
`git COMMAND -h` for the options of one.

```sh
bin/omg --build tools/unix/git.omg git && ./git clone https://github.com/sentrychris/omglang
```

It was written from the descriptions of the formats and protocols and from what
git 2.43 does with the same input, not from its source, which is under the GPL.
Nothing of git's source or tests is in this repository.

| | |
| --- | --- |
| [`main.omg`](main.omg) | the program: options before the command, aliases, the table of commands |
| [`commands/`](commands) | one file for each group of commands: what they take and print |
| [`options.omg`](options.omg) | reads options from a short description of them |
| [`say.omg`](say.omg) | errors, advice, questions, the pager |
| [`store.omg`](store.omg), [`packs.omg`](packs.omg), [`delta.omg`](delta.omg), [`packing.omg`](packing.omg), [`unpacking.omg`](unpacking.omg) | objects: single ones, packs, differences between them |
| [`sound.omg`](sound.omg), [`guard.omg`](guard.omg) | whether an object is as it should be; names that would harm other systems |
| [`refs.omg`](refs.omg), [`names.omg`](names.omg) | branches, tags and their logs; what `main~3^2:file` means |
| [`index.omg`](index.omg), [`work.omg`](work.omg), [`files.omg`](files.omg), [`sparse.omg`](sparse.omg) | what goes into the next commit; files on the disk |
| [`paths.omg`](paths.omg), [`wild.omg`](wild.omg), [`ignored.omg`](ignored.omg), [`attributes.omg`](attributes.omg) | which files are meant |
| [`walk.omg`](walk.omg) | which commits `log` and `rev-list` show, and in which order |
| [`commits.omg`](commits.omg), [`trees.omg`](trees.omg), [`changes.omg`](changes.omg), [`similar.omg`](similar.omg), [`moves.omg`](moves.omg) | commits, trees, what changed between two, what was renamed |
| [`difference.omg`](difference.omg), [`patch.omg`](patch.omg), [`combined.omg`](combined.omg), [`merges.omg`](merges.omg), [`three.omg`](three.omg) | showing changes, those of merges too |
| [`pretty.omg`](pretty.omg), [`graph.omg`](graph.omg), [`dates.omg`](dates.omg) | how a commit is printed |
| [`merging.omg`](merging.omg), [`sequence.omg`](sequence.omg), [`steps.omg`](steps.omg) | merging; rebase and cherry-pick, which stop and go on |
| [`quarantine.omg`](quarantine.omg) | where what is pushed waits until it may stay |
| [`signing.omg`](signing.omg), [`titles.omg`](titles.omg) | signatures of commits and tags; what a merge says about itself |
| [`talk.omg`](talk.omg), [`web.omg`](web.omg), [`serving.omg`](serving.omg), [`receiving.omg`](receiving.omg), [`sending.omg`](sending.omg), [`fetching.omg`](fetching.omg) | other computers: over ssh, http, https and folders; both sides |
| [`importing.omg`](importing.omg), [`exporting.omg`](exporting.omg), [`mails.omg`](mails.omg), [`applying.omg`](applying.omg) | streams, mails and patches |

## How it was compared

`tests/run.sh git` plays 72 scripts with about 760 lines and compares what
is printed and what is left behind with what git 2.43.0 did. `NAME.differs`
beside a script is where ours says something else on purpose.

By hand, with both programs side by side on repositories made at random:
11,500 questions to `log` and `rev-list` about which commits are shown (all but
4 the same), 2,000 diffs of random changes (all but 4), 2,000 merges as
combined diffs (1,952), 1,360 rounds of random `commit`, 1,000 of `log -L`, 760
rebases, 300 rounds of random work after which both repositories were the same
byte for byte as `fast-export` writes them. Two mistakes in ten are easy to miss
this way; what nobody has done yet is daily work with it over weeks.

## Signatures

[`signing.omg`](signing.omg) hands commits and tags to another program and reads
what it answers: `gpg`, `gpgsm`, or `ssh-keygen` with `gpg.format = ssh`. The last
one is [here](../ssh/README.md), so nothing has to be installed for it. Everything
that makes a commit goes by `-S` and `commit.gpgSign`, a rebase also when it goes on
later. `verify-commit`, `verify-tag`, `tag -v`, `log --show-signature`, `%G?`
and its relatives and `merge --verify-signatures` check.

It was compared with git 2.43 with keys of `ssh` and OpenSSH 9.6, with GnuPG 2.4,
and with a made-up `gpg` that answers what a real one says rarely: a key that is
too old, a revoked one, two signatures at once. Three things are different:

- A tag that cannot be signed is not made. git 2.43 makes one without a signature
  when it was `ssh-keygen` that failed.
- `git log` goes on after a commit with a signature of a kind that nobody knows.
- `fast-export` finds signatures of all three kinds in tags, not only those of `gpg`.

## For others

`git daemon` ([`daemon.omg`](commands/daemon.omg)) answers `git://`. One program
listens and starts itself once more for each connection; that one reads what is
wanted, looks whether it may be had, and starts `upload-pack`, `receive-pack` or
`upload-archive`. `git shell` ([`shell.omg`](commands/shell.omg)) is a shell for
people who may use git on a computer and nothing else.

Started by the name `git-upload-pack`, `git-receive-pack`, `git-upload-archive` or
`git-shell`, the program is that command. The git of another computer asks for these
names through ssh, so OMG OS has links for them. Elsewhere:

```sh
for name in git-upload-pack git-receive-pack git-upload-archive git-shell; do ln -s git $name; done
```

What is pushed lies in `objects/tmp_objdir-...` until the hook `pre-receive` has said
yes ([`quarantine.omg`](quarantine.omg)). When it says no, nothing of it stays. A hook
sees both the new objects and the old ones, and cannot change branches meanwhile.

Different from git 2.43 on purpose:

- A connection that says nothing for 60 seconds is closed; there `--init-timeout` is
  without end when it is not given.
- When all places are taken, whoever has most connections that have not said yet what
  they want loses one of them.
- A folder in the list can end with `/`.
- `--detach` says when it cannot listen, instead of ending in silence.
- `--syslog` needs the program `logger`, which OMG OS does not have. There a service
  prints to its own log.
- `--user` is for what answers. What listens stays who it was.

## What is not there

- **Signatures with an agent.** `user.signingKey = key::...` and
  `gpg.ssh.defaultKeyCommand` hand a key to `ssh-keygen -U`, which only
  OpenSSH's has: ours knows no agent.
- **Commands:** `bugreport`, `commit-graph`, `diagnose`, `fetch-pack`,
  `filter-branch`, `fsmonitor`, `http-push`, `imap-send`, `instaweb`,
  `merge-index`, `merge-one-file`, `multi-pack-index`, `pack-redundant`,
  `quiltimport`, `scalar`, `send-email`, `send-pack`, `subtree`.
- **Servers and the network:** protocol version 0 and 2 (1 is taken for 0),
  only the "smart" way over http, passwords only as Basic, no certificates of the
  client; the certificate of a server is always checked, whatever
  `http.sslVerify` says. Fetching with `--filter` gets everything. `http.extraHeader`,
  `http.userAgent`, `http.followRedirects` and `credential.useHttpPath` do nothing.
- **Files that only make it faster** are read past and never written: the
  commit graph, bitmaps, `.rev` files, indexes over several packs. The index
  is never written split or sparse, but such ones are read.
- **SHA-1 collisions** made on purpose are not recognised. Repositories with
  SHA-256 are refused.
- `core.ignoreStat` does nothing; `info/grafts` is only read by `replace
  --convert-graft-file`; patterns for the names of functions are our own, so
  the text after `@@` can differ; no `-s subtree`; no `cat-file --use-mailmap`,
  `rev-parse --parseopt`, `grep -O`, `branch --recurse-submodules`, `clone --bundle-uri`.
- An option that is not there is refused with exit code 129. Options that are
  only about speed are taken and do nothing.

## Different on purpose

- Longer advice is in words of our own. The first line of an error, the
  headings of `status`, `CONFLICT` lines and everything for scripts are as git
  has them.
- It refuses to write names that would harm others: `.git` in any
  spelling that a disk of Windows or a Mac takes for it, a link in the place of
  `.gitmodules`, addresses of submodules that begin with a dash.
- `git diff` of merges counts lines right in a few places where git 2.43 does
  not (headings with `-U0`, and after lines that both sides lost).
