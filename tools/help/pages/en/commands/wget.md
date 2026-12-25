# wget

Fetches files from the web.

    wget [OPTIONS] ADDRESS...

Each is saved in this folder, under the name that it has there. When the connection
breaks off, it tries again and goes on where it was. For single questions to a server
there is [curl](curl.md).

## Saving

- `-O FILE`: under this name, everything into one file; `-O -` shows it
- `-P DIR`: in this folder
- `-c`: goes on with a file of which a part is there already
- `-nc`: leaves files alone that are there; without it a second one gets the name
  `photo.jpg.1`
- `-N`: only if it is newer there than here
- `--content-disposition`: under the name that the server says;
  `--trust-server-names` under that of the page that it led to

## Asking

- `-i FILE`: the addresses are in this file, one on each line
- `--spider`: only looks whether it is there
- `-t N`: tries so often; `-T SECONDS` waits so long for an answer; `-w SECONDS` between
  two files
- `--limit-rate=SPEED`: not faster, such as `200k`
- `--max-redirect=N`: goes on so often where an answer leads to
- `--header=LINE`: one more line; `-U NAME` who is asking; `--referer=ADDRESS`
- `--user=NAME`, `--password=WORD`: logs in; `--ask-password` asks for it;
  `--auth-no-challenge` says it at once
- `--ca-certificate=FILE`: also trusts this certificate. Certificates are always checked
- `--no-proxy`: asks directly
- `--compression=auto`: may come packed

## Sending

- `--post-data=TEXT`, `--post-file=FILE`: as a form does
- `--method=METHOD`: another way of asking, with `--body-data=TEXT` or
  `--body-file=FILE`
- `--load-cookies=FILE`, `--save-cookies=FILE`: cookies from a file and into one;
  `--no-cookies` none

## What it says

- `-q`: nothing; `-nv` only the result; `-v` everything, as without these;
  `--show-progress` how far it is after all
- `-S`: also the first lines of the answer
- `-o FILE`: into this file
- `-h`: a short help; `-V` which version it is

## Examples

    wget https://example.com/files/film.mp4
    wget -c https://example.com/files/film.mp4
    wget -P Downloads -i addresses.txt
