# ss

Shows who is connected with this machine, and which programs wait for callers.

    ss [OPTIONS] [state NAME] [FILTER]

Without options it lists what is connected.

- `-l`: only those that wait for callers; `-a` both
- `-t`: TCP; `-u` UDP; `-w` packets as they are; `-x` inside this machine
- `-4`, `-6`: only that kind of address
- `-p`: which program it is
- `-n`: ports as numbers; without it by their names, where there is a list of them
- `-e`: also whose it is; `-o` what it is waiting for, and how long
- `-H`: without the first line
- `-s`: only how many there are
- `-r`: names of machines are not looked up, so this is refused

`Recv-Q` is what has come and nobody has read, `Send-Q` what the other side has not
yet confirmed.

## Which ones

- `state NAME`: only those, such as `established`, `listening` or `time-wait`;
  `exclude NAME` all others
- `sport = :22`: the port here; `dport` the port there; also with `!=`, `<` and `>`
- `src ADDRESS`, `dst ADDRESS`: here and there, also `10.0.0.0/8` or `10.0.0.5:80`
- `and`, `or`, `not`, `( )`: put them together, in quotes because of the shell

## Examples

    ss -tlnp
    ss -tn 'dport = :443'
    ss state established dst 192.168.1.0/24
