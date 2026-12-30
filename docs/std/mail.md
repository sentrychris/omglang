<!-- Made from std/mail.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/mail

Mails, written and read (RFC 5322 and MIME). `std/smtp` sends them.

```omg
import "std/mail" as mail

alloc bill := "Total: 12.50\n"
alloc text := mail.stringify({
    from: "Ada's shop <shop@example.org>",
    to: "Grüße, Köln <bob@example.com>",
    subject: "Your bill №17",
    text: "Dear Bob,\n\nhere is your bill.\n",
    html: "<p>Dear Bob,<p>here is your bill.",
    files: [{name: "bill.txt", data: bill}],
})
alloc m := mail.parse(text)
m.subject                                  # "Your bill №17"
m.to[0].name                               # "Grüße, Köln"
m.files[0].name                            # "bill.txt"
bytes_to_string(m.files[0].data) == bill   # true
```

A mail is a dict with these fields, both when it is written and when it was read:

| Field | What it is | When it was read and is not there |
| --- | --- | --- |
| `from` | who wrote it. Only this field has to be there to write a mail | `none` |
| `to`, `cc`, `bcc`, `reply_to` | people: one of them or a list | `[]` |
| `subject` | a text | `""` |
| `date` | a moment as `time_ms()` gives it. Written: now, if it is left out | `none` |
| `text` | what it says, as plain text | `""` |
| `html` | the same as HTML | `none` |
| `files` | a list of `{name, kind, data, id}` | `[]` |
| `id` | a name that no other mail has. Written: a new one, if it is left out | `none` |
| `answers`, `references` | the `id` of the mail that this one answers, and a list of those before it | `none`, `[]` |
| `headers` | other headers: a dict of texts, or a list of `[name, text]`, which it is after reading | `[]` |

A person is a text such as `"Ada <ada@example.org>"` or `"ada@example.org"`, or a dict `{name, address}`, which it is after reading.
A text is always exactly one person. So what somebody typed into a form cannot become a second one, whatever is in it.

Of a file only `data` has to be there, bytes or a text. `kind` is a type such as `"application/pdf"`; without it the end of the
name decides. Two kinds of files are special:

- A picture that the HTML shows: give it an `id` and write `<img src="cid:ID">`.
- An invitation: `{name: "invite.ics", kind: "text/calendar; method=REQUEST", data: ...}`. Programs with a calendar show it with buttons.

An answer to a mail `m` has `{to: m.reply_to == [] ? m.from : m.reply_to, answers: m.id, references: m.references}`, and programs
show both together.

What this module does not do: sign or encrypt mails, or write to people whose address has other letters than a to z before the `@`.
(The names of computers may have any: `"ada@bücher.example"`.)

| | |
| --- | --- |
| [`stringify`](#stringify) | A mail as it travels: ASCII only, with lines that end in CR LF. |
| [`recipients`](#recipients) | The addresses of all who get a mail, from `to`, `cc` and `bcc`, each once. |
| [`parse`](#parse) | What is in a mail: the fields above. |
| [`tree`](#tree) | A mail as it is built, for programs to which `parse` does not tell enough: the outermost part, with the others in it. |
| [`Part`](#part) | One part of a mail: a text, a file, or a box with other parts. |
| [`Part.header`](#partheader) | The first header of this name in plain letters, or `""`. |
| [`Part.bytes`](#partbytes) | What is in it, unpacked. |
| [`Part.text`](#parttext) | The same as a text, by the character set that the mail names. |
| [`address`](#address) | One person that a program or a user has written, as `{name, address}`. |
| [`is_address`](#is_address) | Is this an address, without a name, to which a mail can go? |
| [`addresses`](#addresses) | The people of a list as mails have it, with commas between them. |

## stringify

```omg
mail.stringify(mail: Dict, options := {}): String
```

A mail as it travels: ASCII only, with lines that end in CR LF. Texts and names of other alphabets are packed in the way that
all programs for mail understand.

```omg
alloc plain := mail.stringify({from: "ada@example.org", to: ["bob@example.com", "Eve <eve@example.com>"], subject: "Hi", text: "Hello"})
mail.parse(plain).to[1].address                                 # "eve@example.com"
mail.stringify({from: "ada@example.org", to: "bob"})            # ValueError
mail.stringify({from: "ada@example.org", atachments: []})       # ValueError
```

The end of a line in a subject, a name or a header becomes a blank, because it would begin a header of its own.

The people in `bcc` are not named in the mail, that is their point; `recipients` has them. With the option `bcc: true` they are, for a
copy that one keeps.

## recipients

```omg
mail.recipients(mail: Dict): [String]
```

The addresses of all who get a mail, from `to`, `cc` and `bcc`, each once.

```omg
mail.recipients({from: "ada@example.org", to: "Bob <bob@example.com>", bcc: ["eve@example.com", "bob@example.com"]})
    # ["bob@example.com", "eve@example.com"]
```

## parse

```omg
mail.parse(b: List | String): Dict
```

What is in a mail: the fields above. It never fails: many programs write mails that break the rules, and what cannot be understood
is taken for what it most likely is.

```omg
alloc got := mail.parse("From: Ada <ada@example.org>\nSubject: =?utf-8?Q?Gr=C3=BC=C3=9Fe?=\nDate: Tue, 29 Dec 2026 12:00:00 +0100\n\nHello\n")
got.from.address                           # "ada@example.org"
got.subject                                # "Grüße"
got.date                                   # 1798542000000
got.text                                   # "Hello\n"
got.html                                   # none
```

Everything in it was written by a stranger:

- `from` is what the mail says. Anybody can write anything there.
- `html` can hold scripts and pictures that tell the sender who has read it. `html.clean` of `std/html` takes out what is dangerous.
- The `name` of a file is never a path and has no characters that hide what it is. It may be there twice. Files without a name
  get one such as `"part-2.pdf"`.

When there is only HTML, `text` is `""`. `html.text_of(m.html)` of `std/html` gives the words.

## tree

```omg
mail.tree(b: List | String): Part
```

A mail as it is built, for programs to which `parse` does not tell enough: the outermost part, with the others in it.

```omg
alloc top := mail.tree("Content-Type: text/plain; charset=iso-8859-1\nX-Sent-By: robot\n\nHi")
top.kind                                   # "text/plain"
top.params.charset                         # "iso-8859-1"
top.header("x-sent-by")                    # "robot"
top.text()                                 # "Hi"
top.parts                                  # []
```

Like `parse` it never fails.

## Part

```omg
mail.Part(p: Dict)
```

One part of a mail: a text, a file, or a box with other parts. `tree` makes them.

| Field | What it is |
| --- | --- |
| `kind` | the type in small letters, such as `"text/html"`. A box is `"multipart/..."` |
| `params` | what stands behind the type: `{charset: "utf-8"}` |
| `headers` | all headers of this part as they came, `[[name, text]]` |
| `name` | the name of the file, or `""` |
| `id` | the name by which HTML speaks of it, or `""` |
| `inline` | whether it is to be shown with the text, and not as a file |
| `parts` | the parts in it |

## Part.header

```omg
header(name: String): String
```

The first header of this name in plain letters, or `""`.

## Part.bytes

```omg
bytes(): Bytes
```

What is in it, unpacked.

## Part.text

```omg
text(): String
```

The same as a text, by the character set that the mail names. `"\n"` ends each line.

## address

```omg
mail.address(text: String): Dict
```

One person that a program or a user has written, as `{name, address}`. It has to be exactly one with an address to which a mail can go;
all else is a ValueError. The name of the computer comes back as the network has it.

```omg
mail.address("\"Lovelace, Ada\" <ada@Example.org>")        # {name: "Lovelace, Ada", address: "ada@example.org"}
mail.address("ada@bücher.example").address                 # "ada@xn--bcher-kva.example"
mail.address("ada@example.org, bob@example.org")           # ValueError
```

## is_address

```omg
mail.is_address(text: String): Bool
```

Is this an address, without a name, to which a mail can go? Whether somebody reads it there is only known when they answer.

```omg
mail.is_address("ada@example.org")                         # true
mail.is_address("ada@example")                             # true
mail.is_address("ada@")                                    # false
mail.is_address("Ada <ada@example.org>")                   # false
```

`"ada@example"` is right because networks of a house or a company have such names.

## addresses

```omg
mail.addresses(text: String): [Dict]
```

The people of a list as mails have it, with commas between them. It never fails: whoever has no address there gets the address `""`.

```omg
mail.addresses("Ada <ada@example.org>, bob@example.org (Bob)")[1]        # {name: "Bob", address: "bob@example.org"}
mail.addresses("Friends: ada@example.org, bob@example.org;")[0].address  # "ada@example.org"
```
