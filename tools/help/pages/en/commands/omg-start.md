# omg-start

What this computer starts when it is switched on, and the order of it.

    omg-start
    admin omg-start [OPTION]

It is for computers with UEFI, whose firmware keeps a list of systems and tries them one
after the other. Without an option it shows that list.

- `--next ENTRY`: start this one the next time, and only then
- `--first ENTRY`: put this one in front of the others
- `--setup`: show the setup of the firmware the next time, where that is possible
- `--wait SECONDS`: how long OMG OS shows the other systems before it starts by itself,
  up to 250. With 0 it does not, unless a key is held down
- `--add`: enter this OMG OS again, when another system has taken it off the list
- `--remove ENTRY`: remove an OMG OS that is not there any more

An `ENTRY` is its number, or a part of its name that no other one has. Entries of other
systems get another place in the order at most: they are never changed or removed.

It has not been tried with the firmware of a real computer yet, only with that of
simulated ones.

## Examples

    omg-start
    admin omg-start --next windows
    admin omg-start --wait 10
