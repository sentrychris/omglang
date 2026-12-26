# traceroute

Shows which machines pass on what is sent to another one, and how long each takes.

    traceroute [OPTIONS] HOST [BYTES]

Each line is one machine further. A `*` means that this one said nothing, which many do on
purpose; what counts is whether machines behind it are there.

- `-I`: asks as [ping](ping.md) does; some machines only answer that
- `-n`: shows addresses and no names
- `-f FIRST`: starts with this machine on the way
- `-m MOST`: goes no further than this; 30 without it
- `-q QUESTIONS`: how often each of them is asked; 3 without it
- `-N AT-ONCE`: how many questions are on their way at the same time
- `-w MOST,HERE,NEAR`: how long to wait: at most so many seconds, and so many times as
  long as answers from the same machine and from the one behind it have taken
- `-p PORT`: the first port that is asked
- `-s ADDRESS`: asks from this address of this machine
- `-F`: questions do not go in pieces
- `-h`: a short help
- `-4`, `-6`: only that kind of address

## Example

    traceroute -n example.com
