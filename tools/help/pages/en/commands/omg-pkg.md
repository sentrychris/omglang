# omg-pkg

Installs programs, and gets the packages that a project in OMG uses.

    omg-pkg install|upgrade|uninstall [OPTION]... NAME|ADDRESS...
    omg-pkg installed | search [WORD] | show NAME|ADDRESS
    omg-pkg source [add NAME ADDRESS | remove NAME | list]
    omg-pkg new|add|remove|fetch|update|list|check|pack [OPTION]... [NAME]...
    omg-pkg publish | withdraw NAME VERSION WHY
    omg-pkg source new DIR NAME | publish DIR | withdraw DIR NAME VERSION WHY

Programs and packages come from sources that you add yourself, or from Git repositories that
everybody can read, by their address: `https://github.com/ada/shapes`. `@1.2` behind a name
or an address asks for that version or a later one that fits. Each list of a source is
signed, and is only believed with the key that you accepted. The window
[Software](../programs/software.md) does the same for programs.

An installed program can do everything that you can do. Add only sources of people you
trust. `omg-pkg` says what the code of a package can do, such as use the network, and when
a new version can do more. Versions from a public list are left alone for three days,
unless you name one exactly.

- `--from NAME`: take it from this source, when more than one has it
- `--key KEY`: the key that a source must have, or for `publish` and `withdraw` the file
  with the secret one
- `--everybody`: `install`, `upgrade`, `uninstall`, `installed`, `source add` and `source
  remove` for everybody who uses this computer. Those who may change the system can do
  that, and are asked for their password
- `--prefix DIR`: install into `DIR/bin` and `DIR/share`, and not into `~/.local`
- `--instead`: install also when another program has the same command
- `--new-author`: also when somebody else has signed it than the version before
- `--to NAME`: `publish` and `withdraw` for this list, when more than one takes packages
- `--offline`: use only what was fetched before
- `--locked`: `fetch` takes exactly what `omg.lock` says
- `--path DIR`: `add` uses a package in a directory
- `--program`: `new` starts a program and not a library
- `-o`, `--output FILE`: where `pack` writes the archive, or `publish` and `withdraw` what
  they would send to a public list

In a project, `omg.toml` names the packages that it uses, and `omg.lock` keeps which
version of each was chosen. `fetch` puts them into the directory `packages`.

## Examples

    omg-pkg source add school https://example.org/omg
    omg-pkg install clock
    omg-pkg install https://github.com/ada/clock
    omg-pkg install --everybody clock
    omg-pkg upgrade
    omg-pkg new --program hello
