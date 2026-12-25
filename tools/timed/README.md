# The time from the network

`timed` keeps the clock of a computer right. It asks time servers (NTP
version 4, RFC 5905), finds out which of them can be believed, and makes
the clock go a little faster or slower until it is right. On OMG OS it runs
from the start on, as a service.

```sh
timed status              # is the clock right, and what do the servers say?
timed ask                 # ask once, and change nothing
timed ask ntp.example     # a certain server
service off timed         # from now on somebody sets the clock by hand
service log timed         # what it did
```

## Which servers

Those that the local network names (by DHCP), and those in the file
`/etc/time.toml`:

```toml
servers = ["ntp.example", "10.0.0.5", "[2001:db8::1]:1234"]
network = false     # not the ones that the local network names
```

Without the file it is `time.cloudflare.com`, which is open to everybody. A
change counts within ten seconds. A file with a mistake in it changes
nothing, and the log says what is wrong with it.

One name can stand for several servers. `timed` asks four, or as many as
there are names, up to eight.

## How it works

- **Whom it believes.** Each server says a time and how wrong that can be.
  `timed` goes by the ones that agree, if they are more than half of all.
  One wrong server among three does no harm. When there is no such
  majority it leaves the clock alone and says so.
- **What it measures.** Every answer is compared with the computer's raw
  counter, which nobody sets or steers. The answers of the last minutes or
  hours lie on a line, and its slope says how fast the counter really goes.
  A packet that was held up on its way counts less.
- **What it does.** A clock that is less than 0.128 s off is steered, so that
  time never goes back. One that is further off is set: at once after the
  start, and later when the servers have said so for five minutes.
- **How often it asks.** Four times in the first six seconds, then every 64
  seconds. When it knows the pace of the counter well, less often, down to
  once in 17 minutes. A server that asks to be left alone is left alone.
- **Without a network** the clock goes on at the pace that is known, also
  after a restart: `/var/lib/timed/state.toml` keeps it, and the time. A
  computer without a battery for its clock starts with that time.
- **Leap seconds** are handed to the kernel on the day on which they come.

| File | |
| ---- | - |
| [`timed.omg`](timed.omg) | The program |
| [`service.omg`](service.omg) | When it asks whom, and what follows from the answers |
| [`server.omg`](server.omg) | What is known about one server |
| [`choose.omg`](choose.omg) | Which servers agree |
| [`line.omg`](line.omg) | The pace of the counter |
| [`packet.omg`](packet.omg) | The question and the answer |
| [`settings.omg`](settings.omg) | `/etc/time.toml` |
| [`real.omg`](real.omg) | The clock and the network of this computer. The tests put others in its place |

Other programs can read `/run/timed/status.json`, which is written after each
round of questions: whether the clock is `right`, how wrong it can be at
most (`distance`, in microseconds), and what each server said.

## Safety

- The question carries eight random bytes and comes from a random port. An
  answer without those bytes, or from another address, does not count. So
  nobody who cannot see the question can answer it.
- **Who sits between this computer and all its servers can still give it a wrong
  time.** NTP is neither encrypted nor signed. That would take NTS (RFC 8915),
  which is not there yet.
- `timed` runs as root, because only root may change the clock.

## Limits

- It is no time server for others.
- The names of `pool.ntp.org` are not built in: a system has to apply for names
  of its own there. In `/etc/time.toml` they work.
- For Linux and OMG OS.

Tests: `tests/run.sh timed`. In `os-net` and `os-system` it sets the clock of
OMG OS in QEMU, with servers on the computer that runs the tests. It has not
run on a real computer yet.
