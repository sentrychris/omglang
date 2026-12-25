# curl

Asks web servers, and shows or saves what they answer.

    curl [OPTIONS] ADDRESS...

The answer goes to standard output, unless `-o` or `-O` saves it. To fetch files,
[wget](wget.md) is simpler; this one is for asking exactly what you want.

## Saving

- `-o FILE`: into this file; `-O` under the name that it has there; `-J` with it: under
  the name that the server says
- `--output-dir DIR`: in this folder; `--create-dirs` makes it
- `-C -`: goes on with half a file; `-C OFFSET` from this byte on
- `-R`: with the time of change that it has there

## Asking

- `-L`: goes on where the answer leads to; `--max-redirs N` so often at most
- `-I`: only the first lines, without what is behind them
- `-X METHOD`: another way of asking, such as `DELETE`
- `-H LINE`: one more line, such as `'Accept: text/plain'`
- `-A NAME`: who is asking; `-e ADDRESS` where you come from
- `-r FROM-TO`: only these bytes
- `-u NAME:PASSWORD`: logs in; without the password it asks for it;
  `--oauth2-bearer TOKEN`
- `-b COOKIES`: sends these, or those in a file; `-c FILE` writes down the ones that
  come; `-j` leaves out of the file those that end with the program
- `-g`: takes `[ ]` and `{ }` in the address as they are. Without it `photo[1-9].jpg` is
  nine addresses, and `{a,b}.html` two
- `--compressed`: may come packed, and is unpacked
- `-0`: speaks HTTP/1.0

## Sending

- `-d DATA`: as a form does; `-d @FILE` out of a file; `--data-raw`, `--data-binary`,
  `--data-urlencode` for data with special characters; `-G` puts it into the address
- `--json DATA`: as JSON
- `-F NAME=VALUE`: as a form with files, `-F photo=@me.jpg`; `--form-string`
- `-T FILE`: puts this file there

## What it says

- `-i`: also the first lines of the answer; `-D FILE` into a file
- `-f`: an answer such as "404 Not Found" is an error and is not shown;
  `--fail-with-body` shows it
- `-s`: without how far it is and without errors; `-S` with it: errors after all
- `-v`: all that is said, in both directions
- `-w FORMAT`: writes something at the end, such as `'%{http_code}\n'`
- `-#`: a simple bar
- `-N`: shows everything as soon as it comes
- `-h`: a short help; `-V` which version it is

## Time and ways

- `-m SECONDS`: no longer than that; `--connect-timeout SECONDS` until somebody answers
- `--retry N`: tries again; `--retry-delay SECONDS`, `--retry-connrefused`,
  `--retry-all-errors`
- `--limit-rate SPEED`: not faster, such as `200k`
- `-x PROXY`: through this machine; `-U NAME:PASSWORD` for it; `--noproxy LIST` not to
  these
- `--cacert FILE`: also trusts this certificate. Certificates are always checked, so `-k`
  is refused
- `--resolve HOST:PORT:ADDRESS`: takes this address for the name
- `--unix-socket FILE`: asks a program on this machine
- `-4`, `-6`: that kind of address, for an address and not for a name
- `-q`: without effect, as there is no file with settings

## Examples

    curl https://example.com/
    curl -LO https://example.com/files/photo.jpg
    curl -s -o /dev/null -w '%{http_code}\n' https://example.com/
    curl --json '{"name": "Ada"}' https://example.com/people
