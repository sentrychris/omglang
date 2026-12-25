# service

Shows the programs that work in the background, and starts and stops them.

    service
    service start | stop | restart NAME
    service on | off NAME
    service log NAME

- `start NAME`, `stop NAME`, `restart NAME`: now
- `on NAME`, `off NAME`: from now on, at every start of the machine
- `log NAME`: the last lines of what it has written
- `reload`: reads the descriptions of the services again

Without anything it lists them, with how each of them is. Everything that
changes something is for root: see [admin](admin.md). The descriptions are in
`/etc/services` and `/usr/lib/services`.

## Examples

    service
    admin service restart sound
    service log sound
