# Passwords that programs keep

`omg-keys` holds passwords for programs, encrypted with the password that somebody logs in with. The
[mail program](../mail/README.md) uses it. For people: [omg-keys](../help/pages/en/commands/omg-keys.md).

```
import "../keys/ask.omg" as keys

if keys.state() == "open" { keys.put("mail/9f31c2a7", password, "Mail of ada@example.org") }
alloc p := keys.get("mail/9f31c2a7")       # none: there is none, or nobody can say
```

| | |
| --- | --- |
| [`ask.omg`](ask.omg) | for programs: asking the service |
| [`keys.omg`](keys.omg) | the service (`--serve`), and the command |
| [`ring.omg`](ring.omg) | the file |

- The file, `~/.local/share/omg/keys.json`, has a random key that everything is encrypted with (ChaCha20-Poly1305), and this key
  encrypted with one made from the password by Argon2id. So another password changes one line, and guessing takes
  time and memory for each try.
- The service begins with the session: [`tools/login`](../login/README.md) starts it and hands it the password through a
  pipe. It ends with the session. Its socket is in `XDG_RUNTIME_DIR`, and it answers only the same user.
- When people change their password, the login service tells it the new one. When an administrator does that, the file is shut until
  somebody says the old one, or gives up what is in it.
- Without a password for logging in, or without that service (on another Linux), nothing is kept, unless somebody opens it with
  `omg-keys open`. Programs then ask each time.

**What it does not do:** every program that runs as this user can ask for every password while the file is open. It could read
the user's files as well, and watch the keys on the screen's server. The encryption helps against others who have
the disk or a copy of it. Its cryptography was written here and not checked by anybody outside of the project.

Tests: `tests/run.sh keys`, and in `tests/run.sh login` that it opens and changes with the login.
