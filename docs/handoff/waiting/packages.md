# Packages: omg-pkg, packages from Git, the public list (L66)

State of 2026-12-30, 02:45 UTC. Finished and on main, but for one step that only the owner can do. Nothing is half written.

## One step waits for the owner: the public list

`omg-pkg` can publish to a public list, and no list is there yet. It is a public repository `omg-packages` in the
owner's GitHub account, with GitHub Pages; it costs nothing and needs no server.

**The owner said yes to it** on 2026-12-29 at 19:53 UTC ("Yes, once it is on main", to "Set up a public list of OMG
packages in your GitHub account?"). It has been on main since 2026-12-30 (`de8b3893`, pull request 215). So it can be done now,
and does not have to be asked for again. An agent cannot do it: the two keys have to be made on the owner's computer.
**No agent should ever see them or ask for them.**

What the owner does, about 15 minutes. Why it is done like this: `docs/14-keeping-a-list.md`.

1. In PowerShell, in the folder of this repository, with main pulled:

   ```powershell
   bin\omg.exe tools\pkg\index.omg new ..\omg-packages omg sentrychris/omg-packages
   ```

   It says where the two keys are. `omg.sec` is the key of the list: onto a USB stick or into a password manager, with a
   copy. It is needed once a year. `omg-signer-1.sec` is for step 3.
2. On <https://github.com/new> make `omg-packages`, public, with nothing else ticked. Then

   ```powershell
   cd ..\omg-packages
   git init -b main
   git add -A
   git commit -m "A list of packages"
   git remote add origin https://github.com/sentrychris/omg-packages
   git push -u origin main
   ```

   The first run of "Publish" fails, because it has no key yet.
3. In the new repository: Settings, Environments, New environment, `publish`. Deployment branches: Selected branches, add
   `main`. Environment secret `OMG_INDEX_KEY`: both lines of `omg-signer-1.sec`. Then delete that file.
4. Settings, Pages: Source is "GitHub Actions". Settings, Rules, New branch ruleset, Active, for the default branch: require a pull
   request, require the status check `Is it all right?` with branches up to date, block force pushes.
5. Actions, Publish, Run workflow. When it is green, the list is there.

After that, for an agent:

- Look at the list from outside: `omg-pkg source add omg https://sentrychris.github.io/omg-packages --key ...` with the
  public key from `site/key.pub` of that repository.
- Put address and public key into `tools/pkg/packages.toml`. It lies beside `omg-pkg` in a release, so from the next
  release on `omg-pkg` knows the list by itself.
- Publish a first small package, as an author would.
- **The list's two workflows have never run on GitHub.** Their steps were run by hand with a repository on disk. Expect that
  something small has to be repaired, in `tools/pkg/list/` and in the new repository.

## Where things are

| | |
| --- | --- |
| `tools/pkg/pkg.omg` | the command `omg-pkg` |
| `tools/pkg/index.omg`, `keep.omg` | `omg-index`, for who keeps a list: `new`, `signer`, `check`, `sign` |
| `tools/pkg/list/` | the files of a new list, with its two workflows |
| `git.omg`, `repos.omg` | read repositories over https, without git |
| `reach.omg` | what the code of a package can reach |
| `submit.omg`, `author.omg`, `alike.omg` | publishing, signatures of authors, names that look alike |
| `resolve.omg`, `project.omg`, `source.omg`, `programs.omg` | which versions, `omg.lock`, signed sources, installed programs |
| `tests/pkg.sh`, `tests/pkg/` | the suite; `web.sh` is apart, because it uses the real internet |

For users `docs/13-packages.md`, for keepers `docs/14-keeping-a-list.md`, the reasons in `docs/adr/0081-packages-for-everybody.md`.

## Not on main yet

Two small commits, in pull request 218 (branch `claude/project-thread-abcpic`):

- `99d7c340`: the release archive with C source gets `omg-pkg.c`. Without it `omg-pkg` needs a minute for one https request
  on systems where omg is built with a C compiler; compiled it is half a second.
- `bac3350a`: tests only, for the same systems: the suite takes 10 minutes there. Before, one on a Mac was cut off after 45.

If that pull request is given up, take these two by themselves. They touch `scripts/release.sh`, `scripts/check-release.sh`,
`docs/agents/releasing.md` and `tests/pkg*`, and nothing in `src/` or `bin/`.

## What passed

- Suite `pkg` on main (`be2ef477`), Linux x86-64: 248 of 248. The same files of `tools/pkg` on Linux on ARM and a Mac with
  ARM: 248 of 248; Windows: 235 of 235, some do not apply there (run 52610954690). A Mac with Intel, with the two commits
  above: 248 of 248 (run 52636686592).
- `tests/pkg/web.sh` with GitHub, GitLab, SourceHut and Bitbucket: on Linux x86-64 after the last changes, on ARM and
  Windows before them.
- Archives of a release, made and used with `scripts/check-release.sh`: Linux x86-64 and the one with C source, with the two commits above.
- Another agent attacked it and found 18 faults. All are repaired, most of them with a test. Nobody outside of the
  project has reviewed it; `docs/13-packages.md` says so, and that has to stay.

## Never tried

A real public list, its workflows on GitHub, a package by a stranger, a repository that needs a password, Codeberg (it
answered our machines with 429).

## Traps

- **A new builtin needs a line in `tools/pkg/reach.omg`** (`BY` or `HARMLESS`), or the suite `pkg` fails. That is on purpose:
  otherwise `omg-pkg` would say nothing about what it can do. When branches with new builtins are joined, keep the lines of all.
- A new way to import something has to be followed in `reach._led_to` exactly as the compiler does it. Otherwise a package can
  hide what it does.
- The list's workflows use one commit of this repository (`ref:` in both files). A repair in `tools/pkg` reaches the list
  only when that is changed there.
- A push made with `GITHUB_TOKEN` does not make GitHub Pages show a branch. So the list uses `upload-pages-artifact` and `deploy-pages`.
- `tests/pkg/web.sh COMMIT` reads the sample list in `tests/pkg/site` from GitHub at that commit. Its key was thrown away.
- In tests `LC_ALL=C sort`: Macs sort names in another order.

## Later, if somebody needs it

A list is fetched whole each time (12 MB at 20,000 versions). There are no limits at run time on what a package may do. A
package cannot lie in a folder of a repository.
