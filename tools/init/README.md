# The first program

`/bin/init` is the program that the kernel of OMG OS starts, and that
starts everything else: the window server, the sound server, the
desktop. It starts them in order, starts them again when they crash,
keeps what they print, and stops them before the machine is switched
off. [ADR 5](../../docs/adr/0005-layout-and-start.md) says why it is
like this.

| File | What it is |
| ---- | ---------- |
| [`init.omg`](init.omg) | Process 1 |
| [`services.omg`](services.omg) | The files that describe services |
| [`log.omg`](log.omg) | `/var/log`: times, limits, one old file for each service |
| [`service.omg`](service.omg) | The `service` command |
| [`control.omg`](control.omg) | Requests to init, for that command and for the desktop |

## Trying it

It needs no OMG OS. With `--root` it keeps to a directory of yours
instead of `/`:

```sh
bin/omg --build tools/init/init.omg init
bin/omg --build tools/init/service.omg service
mkdir -p /tmp/try/etc/services
echo 'run = ["sh", "-c", "while echo tick; do sleep 1; done"]' > /tmp/try/etc/services/clock.toml
./init --root /tmp/try &
./service --root /tmp/try               # what runs, since when
./service --root /tmp/try log clock     # what it printed
./service --root /tmp/try poweroff      # stops the services and init
```

The programs that it starts are those of your machine: `--root` is for
trying out, not for locking something in.

## A service

A file `/usr/lib/services/NAME.toml` for one that comes with the system,
or `/etc/services/NAME.toml` for one of your own. Where both exist, the
second one only has to have what is different:

```toml
run = ["/bin/soundd", "--out", "/dev/dsp", "--socket", "/run/pulse/native", "--shared", "--state", "/var/lib/sound/cards.json"]
user = "sound"
owns = "/run/pulse"
keeps = "/var/lib/sound"
ready = "/run/pulse/native"
restart = "failure"
```

All keys and what they are when they are left out are at the top of
[`services.omg`](services.omg). A key that does not exist or has the
wrong kind of value is an error: the service is not started, and
`service` says why.

- `after` is about the order. A service that is named there and does
  not exist, is off, or fails does not hold up the others. Services that
  wait for each other in a circle are not started.
- A service that ends is started again after 0.2 seconds, then 0.4, 0.8
  and so on up to 30 seconds. After a run of 10 seconds it begins with
  0.2 again.
- A service runs as root unless it names a `user` from `/etc/passwd`.
  `owns` is a directory below `/run` that is made for that user before
  the service starts, and `keeps` one below `/var/lib`, where things are
  still there after the computer was off.
- `memory_rank` says how late a service has to end when memory is used up:
  -1000 is never, 1000 is before all others. It is the `oom_score_adj` of
  Linux.
- `service off NAME` writes `enabled = false` into the file in
  `/etc/services`, and leaves the rest of it alone.

## Logs

What a service prints goes to `/var/log/NAME.log`, and what init itself
says to `/var/log/init.log`. The kernel's own messages (`/dev/kmsg`) go to
`/var/log/kernel.log`, with the time at which each happened. A file that
gets longer than 256 KB becomes `NAME.log.1` and a new one begins.

## Limits

- With `--root` everything runs as you, whatever `user` says.
- `ready` can only be a file that appears. A service that crashes leaves
  its file behind, so init removes it before it starts the service again.
- A service is one process. When it is stopped, programs that it has
  started go on unless it stops them itself.
- OMG cannot remove a directory yet, so directories in `/tmp` and `/run`
  stay, empty, after a restart.

Tests: `tests/run.sh init`.
