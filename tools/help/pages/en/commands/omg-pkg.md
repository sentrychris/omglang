# omg-pkg

Installs programs, and gets the packages that a project in OMG uses.

    omg-pkg install|upgrade|uninstall [OPTION]... NAME...
    omg-pkg installed | search [WORD] | show NAME
    omg-pkg source [add NAME ADDRESS | remove NAME | list]
    omg-pkg new|add|remove|fetch|update|list|check|pack [OPTION]... [NAME]...
    omg-pkg source new DIR NAME | publish DIR | withdraw DIR NAME VERSION WHY

Programs and packages come from sources that you add yourself; there is none at the
beginning. Each list of a source is signed, and is only believed with the key that you
accepted. The window [Software](../programs/software.md) does the same for programs.

An installed program can do everything that you can do. Add only sources of people you
trust.

- `--from NAME`: take it from this source, when more than one has it
- `--key KEY`: the key that a source must have, or for `publish` and `withdraw` the file
  with the secret one
- `--everybody`: `install`, `upgrade`, `uninstall`, `installed`, `source add` and `source
  remove` for everybody who uses this computer. Those who may change the system can do
  that, and are asked for their password
- `--prefix DIR`: install into `DIR/bin` and `DIR/share`, and not into `~/.local`
- `--instead`: install also when another program has the same command
- `--offline`: use only what was fetched before
- `--locked`: `fetch` takes exactly what `omg.lock` says
- `--path DIR`: `add` uses a package in a directory
- `--program`: `new` starts a program and not a library
- `-o`, `--output FILE`: where `pack` writes the archive

In a project, `omg.toml` names the packages that it uses, and `omg.lock` keeps which
version of each was chosen. `fetch` puts them into the directory `packages`.

## Examples

    omg-pkg source add school https://example.org/omg
    omg-pkg install clock
    omg-pkg install --everybody clock
    omg-pkg upgrade
    omg-pkg new --program hello
