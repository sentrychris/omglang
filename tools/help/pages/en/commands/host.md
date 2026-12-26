# host

Asks a name server what it knows about a name, or whose an address is.

    host [OPTIONS] NAME [SERVER]

- `-t KIND`: asks for this kind of entry: `A` and `AAAA` for addresses, `MX` for who takes
  mail, `NS` for the name servers, `TXT` and others
- `-a`: everything that the server wants to say, with all details
- `-r`: only what this server knows itself
- `-T`: over a connection instead of single packets
- `-p PORT`: another port than 53
- `-R TIMES`: how often it asks again
- `-W SECONDS`: how long it waits for an answer
- `-4`, `-6`: only name servers with that kind of address
- `-h`: a short help

Without a server it asks those that this computer uses.

## Examples

    host example.com
    host -t mx example.com
    host 192.168.1.1
    host example.com 9.9.9.9

If the last one answers and the first does not, your own name server is the trouble. You
can choose another one: see [net](net.md).
