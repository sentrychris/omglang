# ping

Asks another machine for a sign of life, and says how long the answer took.

    ping [OPTIONS] HOST

It asks once a second until `Ctrl+C`, and then says how many answers came.

- `-c COUNT`: asks so many times and ends
- `-i SECONDS`: the time between two questions; `0.2` is fine too
- `-w SECONDS`: ends after this time, whatever has come
- `-W SECONDS`: waits so long for the last answers
- `-s BYTES`: how much a question carries, without its head
- `-t HOPS`: over how many machines a question may go
- `-I ADDRESS`: asks from this address of this machine
- `-M do`: a question that is too large for a line on the way does not go in pieces, but
  comes back as an error; `dont` and `want` allow pieces
- `-p PATTERN`: what the question is filled with, as hexadecimal digits
- `-a`: a tone for each answer
- `-D`: with the time in front
- `-n`: shows addresses and no names
- `-O`: also says when an answer has not come in time
- `-q`: only the result at the end
- `-4`, `-6`: only that kind of address
- `-h`: a short help
- `-v`: without effect

It ends with 0 if somebody has answered, and with 1 if not. Some machines never answer
although they work.

## Examples

    ping -c 3 192.168.1.1
    ping example.com

When an address answers and a name does not, the name server is the trouble: see
[host](host.md). [traceroute](traceroute.md) shows where on the way it ends.
