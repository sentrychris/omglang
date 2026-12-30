<!-- Made from std/smtp.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/smtp

Sends mails that `std/mail` writes (SMTP: RFC 5321, 6409, 8314).

```omg
import "std/smtp" as smtp

alloc account := {user: "shop@example.org", password: env("MAIL_PASSWORD")}
smtp.send("mail.example.org", {
    from: "Ada's shop <shop@example.org>",
    to: "bob@example.com",
    subject: "Your bill",
    text: "Dear Bob,\n\nhere is your bill.\n",
    files: [{name: "bill.pdf", data: files.read_bytes("bill.pdf")}],
}, account)
```

The server is the one that takes mails from you: that of your provider, or of your company. It sends them on. For many mails one
connection is enough:

```omg
alloc s := smtp.connect("mail.example.org", account)
try { for m in mails { s.send(m) } } finally { s.close() }
```

| Option | Usually | What it says |
| --- | --- | --- |
| `port` | by `secure` | 465, 587 or 25 for the three ways of `secure` |
| `secure` | by `port` | `"tls"`: encrypted from the beginning, usual for port 465 and when neither is given. `"starttls"`: encrypted after a first word, usual for all other ports; a server that cannot do it is an error. `"none"`: not encrypted, for a server in the same computer |
| `user`, `password` | `none` | who you are. They are only sent encrypted, or to a server in the same computer |
| `token` | `none` | in place of the password: a token of OAuth 2.0, as Google and Microsoft want it (XOAUTH2) |
| `ca`, `trust` | `none` | which certificates are believed, as in `std/tls` |
| `timeout_ms`, `deadline` | 30000, `none` | as in `std/net`. When a mail was handed over the server may take 10 minutes to say yes, because it looks for viruses first and a second try would send the mail twice |
| `name` | `"[127.0.0.1]"` | what this computer calls itself. Some servers without a password want a real name |
| `trace` | `none` | a proc that gets each line that is said, `"> ..."` from here and `"< ..."` from there, without the password |

What goes wrong is one of these, or a `NetError` of the connection:

| Error | What it means | What to do |
| --- | --- | --- |
| `MailError.Login` | the server does not take this name with this password, or wants one and got none | ask for another one |
| `MailError.Refused` | it does not take this mail, or one of its people, and will not later. Nobody got it | tell who wrote it |
| `MailError.Later` | it does not take it now: too many mails, a full disk. Nobody got it | try again, in a quarter of an hour |
| `MailError.Unsure` | the connection broke after the mail was handed over and before the server said yes | nobody knows whether it was sent. A second try may send it twice; it has the same `id` if you set one |
| `MailError.Server` | it cannot do what is needed, as encryption, or says what makes no sense | look at `host`, `port` and `secure` |

`except e: MailError` catches all five. JavaScript has no connections: `start` works there with an object of your own.

| | |
| --- | --- |
| [`send`](#send) | Sends one mail and closes the connection again. |
| [`connect`](#connect) | A connection to a server that is ready for mails: encrypted, and with the password said. |
| [`start`](#start) | The same on a connection that is there already: one that goes through something else, or one of a test. |
| [`Session`](#session) | A connection to a server for mails. |
| [`Session.send`](#sessionsend) | Hands over a mail, a dict as `std/mail` has it, to all in `to`, `cc` and `bcc`. |
| [`Session.send_bytes`](#sessionsend_bytes) | The same for a mail that is written already: one that is sent on, or that another program has signed. |
| [`Session.close`](#sessionclose) | Says good-bye. |

## send

```omg
smtp.send(host: String, mail: Dict, options: Dict := {}): Dict
```

Sends one mail and closes the connection again. The options are those above, and those of `Session.send`.

## connect

```omg
smtp.connect(host: String, options: Dict := {}): Session
```

A connection to a server that is ready for mails: encrypted, and with the password said.

## start

```omg
smtp.start(connection, host: String, options: Dict := {}): Session
```

The same on a connection that is there already: one that goes through something else, or one of a test. It needs `read(most)`,
`write(data)` and `close()`. With `secure: "tls"` it has to be encrypted already.

## Session

```omg
smtp.Session(connection, host: String, options: Dict)
```

A connection to a server for mails. `connect` and `start` make it. It sends one mail at a time: tasks that send beside each other
need a connection each.

`can` says what the server knows: `{SIZE: ["52428800"], PIPELINING: [], ...}`.

## Session.send

```omg
send(mail: Dict, options: Dict := {}): Dict
```

Hands over a mail, a dict as `std/mail` has it, to all in `to`, `cc` and `bcc`.

| Option | Usually | What it says |
| --- | --- | --- |
| `bounces` | the address in `from` | the address to which servers write when the mail cannot be delivered; `""` for nowhere |
| `partly` | `false` | what happens when the server refuses some of the people. Usually nobody gets the mail then, so that it can be put right and sent once. With `true` the others get it |

The answer is `{id, said, refused}`: the id of the mail, what the server said, which is often the name that the mail has in its log,
and `{address: why}` for whom it refused.

## Session.send_bytes

```omg
send_bytes(from: String, to: [String], data: List | String, options: Dict := {}): Dict
```

The same for a mail that is written already: one that is sent on, or that another program has signed. `from` and `to` are only
addresses, and what the mail itself says about them does not count. The answer is `{said, refused}`.

## Session.close

```omg
close()
```

Says good-bye. Closing twice is fine.
