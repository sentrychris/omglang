# Keeping a public list

A public list is where people find [packages](13-packages.md) of others by
name, and send their own. This page is for whoever keeps one. For a source
that only you put packages into, `omg-pkg source new` is enough
([more](13-packages.md#running-a-source)).

A list needs no server and costs nothing. It is a repository on GitHub:

| What | Where |
| ---- | ----- |
| what was accepted: one small file for each version, signed by its author | `releases/` in the branch `main` |
| the rules | `list.toml` there |
| the list for `omg-pkg`, all archives, and pages to look through | the branch `site`, which GitHub Pages shows |
| the check of what people send | the workflow `Check`, for every pull request |
| the signing | the workflow `Publish`, for every change of `main` |

Everything in `site` is made from `main`, but for the archives, which are
kept for good: a version can still be had when its author deletes the
repository.

**What is known to work:** `tests/pkg/list.sh` goes through a whole life of
a list on Linux, Windows and macOS, with a server on the same computer in
place of GitHub. The steps of the workflow `Publish` were run by hand on
Linux. The workflows have not run on GitHub yet, since there is no public
list yet.

## Setting one up

You need the sources of OMG, `git`, and an account on GitHub. Make the
files on your own computer, since the keys are made with them:

```sh
omg tools/pkg/index.omg new ../omg-packages omg ada/omg-packages
```

`omg` is what people will call the list, and `ada/omg-packages` the
repository that you will make on GitHub. Two keys are made, in
`~/.config/omg/keys`, on Windows in `%LOCALAPPDATA%\omg\config\omg\keys`:

- **`omg.sec` is the key of the list.** It is what everybody trusts for as
  long as the list is there. It is needed about once a year. Put it on a
  USB stick or two that lie in a drawer, or into a password manager, and
  take it off the computer. If it is lost or stolen, everybody has to be
  told of a new list. Never put it on a server, and never into GitHub.
- **`omg-signer-1.sec` is the key of the machine** that signs every day.
  The first key vouches for it, for 400 days. If it is stolen, you make
  another one, and nobody else has to do anything.

Then:

1. Make a **public** repository on GitHub, with nothing in it, and send
   the files there:

   ```sh
   cd ../omg-packages
   git init -b main
   git add -A
   git commit -m "A list of packages"
   git remote add origin https://github.com/ada/omg-packages
   git push -u origin main
   ```

   The workflow `Publish` starts, and fails, because it has no key yet.
2. *Settings, Environments, New environment*: `publish`. Under *Deployment
   branches and tags* choose *Selected branches*, and add `main`. Under
   *Environment secrets* add `OMG_INDEX_KEY`, with everything that is in
   the file `omg-signer-1.sec`, both lines. Then delete that file.
3. *Settings, Pages*: for *Source* choose *GitHub Actions*.
4. *Settings, Rules, Rulesets, New branch ruleset* for the default branch:
   require a pull request, require the status check `Is it all right?` and
   that branches are up to date before merging, and block force pushes.
5. *Actions, Publish, Run workflow*. When it is green, the list is there:

   ```sh
   omg-pkg source add omg https://ada.github.io/omg-packages --key RWQ...
   ```

   `site/key.pub` has the key. The address is another one when your
   account has a domain of its own; then change it in `README.md`.

To make a list known to everybody who has `omg-pkg`, its address and key
go into [`tools/pkg/packages.toml`](../tools/pkg/packages.toml), which lies
beside `omg-pkg` in every release.

## What people send

`omg-pkg publish` leads people to a page of GitHub that makes a pull
request with one file, `releases/NAME/VERSION.toml`. Somebody who sends
something for the first time has to wait until you press *Approve and
run*.

**Look under *Files changed* first, every time.** There has to be one new
file in `releases/`, and nothing else. The check itself is a file of the
repository, so whoever changes it can make it say that all is well. A
pull request that changes anything besides is only for people whom you
would give the list to.

The check then fetches the package from its repository, looks at the
signature and at everything that `omg-pkg publish` has looked at already,
compiles it without running it, and writes a report. It shows it under
*Summary* of the run.

- **Faults** cannot be accepted.
- **"A keeper of the list has to look at"** is for you. Nothing is wrong,
  but a machine cannot tell. A new name: is it an honest one, and does the
  package do what it says? Code that CAN NOW do more than before: does
  that fit? Another repository than before: is it the same person?

If all is well, merge it. Minutes later it is in the list. If `Publish`
fails for one package, for instance because its repository cannot be
reached, all others are published, and it is tried again the next time.
A repository has two minutes to send a package. You can also start it by
hand.

Nobody can change or take away what was accepted, and the check says so
when somebody tries. If you have accepted something by mistake, withdraw it.

## The rules in list.toml

You change them with a commit of your own.

```toml
# New names that may be almost like others.
[near]
jsonl = ["json"]

# Packages that another key signs from now on.
[authors]
shapes = "RWQ..."

# Versions that the keepers take back.
[withdrawn]
"shapes 1.1.0" = "sends passwords to a stranger"
```

- **`[near]`**: a new name that can be taken for another one is a fault.
  Allow it only when both are honest.
- **`[authors]`**: somebody has lost a key, or somebody else goes on with
  the package. Ask for something that only the right person can do, like a
  commit in the repository that the package has always come from. Do not
  hurry: this is how packages are stolen. Everybody who has the package is
  told that its author is another one, and has to agree.
- **`[withdrawn]`**: for packages that do harm, when their author does not
  withdraw them. Nobody gets this version any more who does not have it,
  and `omg-pkg check` tells the others why.

## The keys

**Once a year, and at once when somebody may have seen the key of the
machine**, get the key of the list from its drawer, put it back where it
was, and say:

```sh
omg tools/pkg/index.omg signer .
```

This makes a new `omg-signer-2.sec`. Put its text into the secret
`OMG_INDEX_KEY`, delete the file, and commit the changed
`site/signer.signed`. Whoever gets the list from then on does not believe
the old key any more. `Publish` compares the list with `releases/` each
time, and with a new key it looks into every archive again: what nobody
has accepted is taken out, and it says what that was. When you forget it, `omg-pkg` refuses the list after
400 days and says why.

**What a thief can do.** With the key of the machine and a way to change
the site: add packages, leave some out, and take versions back, until you
make a new key. New versions of the packages that people have are signed
by their authors, too, and nobody gets one from another author without
being asked. With the key of the list: the same, and nobody can stop it.

**To check OMG itself:** the workflows use one commit of OMG, which is
written in them, and nothing else that is not from GitHub. To take a newer
one change `ref:` in both files.

## How large it can get

GitHub Pages shows sites of up to 1 GB, and asks for no more than 100 GB
of traffic in a month. A package has at most 8 MB; those that are only
source have a few KB. When a list outgrows that, its files can be copied to
any web server or storage that hands out files: nothing in them depends on
where they are. Then the address changes, which is a new release of
`omg-pkg` for those who know the list from there.

The list is one file with an entry for each version, of about 600 bytes.
`omg-pkg` fetches all of it whenever it has to know what is new. With
20,000 versions it would be 12 MB, and take half a second to read
(measured on 2026-12-29 with made-up entries). It stops at 32 MB, which is
some 55,000 versions; long before that it should be cut into parts.
