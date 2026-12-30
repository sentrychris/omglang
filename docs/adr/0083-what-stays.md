# 83. What stays from version to version, and how something goes away

2026-12-29. Accepted. When version 1.0 comes out is for the maintainer to say, and so is what is
promised from then on: that part is a proposal.

## Context

0.2.0 is out, and people can write programs with it. Ten threads change the language, its
library and its tools at the same time. Nothing said what a program may count on, so each of
them would have answered that by itself.

The 92 programs that tested the language in 0.2.0 were run with the toolchain of today. 86 of them
print what they printed. Four no longer compile, because a name that a file declares twice is an error now;
in two of them it is a file that they import. One sees other kinds of errors from `std/json`, and one
compares the words of an error, which was never allowed. All of that was on purpose. Nobody had
a list of it.

## Decision

### Three numbers

A version is X.Y.Z, as for [packages](0011-packages.md).

| Rises | What it may bring |
| ----- | ----------------- |
| Z | Repairs. A program that ran with X.Y.0 does the same, unless it lived off the mistake that was repaired |
| Y | New things. Before 1.0 also changes that a program can break on, by the rules below |
| X | From 1.0 on the only place where something goes away or gets another meaning |

### What is promised

| Part | Promise |
| ---- | ------- |
| The language | What [the specification](../spec/README.md) says |
| Builtins, and the names of `std/` | Names, the order of parameters, from 1.0 on their names too ([86](README.md)), default values, what comes back, and the kinds of errors that the documentation names |
| The command `omg` | Its options, and that it ends with 0 or not. What it prints for people is not promised; `omg --version` has the number |
| The style of `omg --fmt` ([104](README.md)) | A file that is in it stays in it with every Z. A new Y may change the style, and the changelog says so |
| Files | What `value_to_bytes` writes can be read by every later version, and so can `omg.toml` and `omg.lock` |

Nothing is promised about these. Whoever uses them has to look at each new version:

- the words of an error behind its kind, and the wording of what `--check` and the compiler say;
- how fast something is, how much memory it takes, and when exactly memory is given back;
- `.omgb` files, which only the version that wrote them reads, and the C and JavaScript that `omg`
  writes;
- names that begin with `_`. Those that begin and end with `__` belong to the language, and a program
  that makes up one of its own may find it taken;
- files in a folder below `std/` (`std/tls/records.omg`): parts of the module with the name of the
  folder;
- raw mode, and what a page or a comment calls experimental;
- everything in `tools/`, `src/`, `examples/` and OMG OS. They are programs, and no libraries.

### Rules for a change

1. **What is new was an error before.** New syntax has to be a SyntaxError in the version before. A new
   word is a word only where no name can stand (`type Pet := ...`), so no program loses the name of a
   variable. A new builtin steps back behind whatever the program declares with its name, as all do
   ([105](0105-a-variable-is-called-by-its-name.md)).
2. **Nothing changes its meaning without a word.** A line may stop to compile, or raise where it did
   not. It may not go on and do something else. Where the meaning of a form has to change, there is a
   version in between in which it is an error. Only for how a value is shown there can be none: that changes once,
   before 1.0 and in one version ([80](0080-operators-for-classes.md), [103](0103-texts-in-lists-are-in-quotes.md),
   [115](0115-none-is-shown-as-none.md)).
3. **What goes away is outdated first.** It keeps working, is marked with what to write in its
   place, and `omg --check` names each line that uses it. Before 1.0 it goes away with the next Y at
   the earliest, and what `std/` has marked goes away only with 1.0, all at once. From 1.0 on it stays
   for a year at least, and goes with an X.
4. **A program is not told at run time.** Something outdated prints nothing when it runs: what a program
   writes belongs to the program.
5. **Each change that a program can break on stands in the changelog** under *Can break a program*,
   with what to write in its place.

Two kinds of changes do not wait for a version in between, and are named in the changelog as what they
are: repairs of what contradicts the specification, and of security. Ciphers, versions of TLS and
the list of authorities may change in every version. A limit that protects a program (how large an answer
may be, how long to wait) may be made smaller only as a repair of security, and larger only with a Y.

What breaks programs, and what does not:

| Change | Can break a program |
| ------ | ------------------- |
| A new module, a new name in a module, one more builtin | no |
| One more parameter at the end, with a default value | no |
| One more key in a dict that comes back | no; so a program does not count the keys of such a dict |
| Another kind of error, or an error where there was none | yes |
| A type for something that had none, or a narrower one | yes |
| One more name in an interface | yes: objects that fitted do not any more |
| Another default value, another order of what comes back | yes |

### A program for more than one version

`omg = "0.4"` in `omg.toml` names the oldest OMG that a package needs, and `omg-pkg` takes no older one. A
program cannot use a builtin where it is there and do without it elsewhere: a name that nothing declares is an
error before the program begins (decision 95). Whoever wants to run on 0.3 writes for 0.3; what it can do
runs on later ones too. An error of a kind that an older version calls otherwise is caught with both
names: `except err: ValueError | FileError`.

### How outdated things are marked

With a comment right above the `proc`, `class`, `alloc` or `type`, in exactly this form. The version
is the first that has the mark, and the rest, which may go on in the next lines, says what to write in its place:

```
# Outdated since 0.4.0: use csv.parse(text, {delim: ";"}).
proc parse_with_delim(text: String, delim: String): [[String]] { ... }
```

`omg --check` and the language server read it, for modules of `std/`, of a package and of the
program itself. They name each line in another file of the program that uses it, not those in `std/`
and in packages. Outdated syntax and builtins are known to the compiler. An outdated thing is no error:
`omg --check` still ends with 0.

### Repairs for older versions

Before 1.0 only the newest version gets them. From 1.0 on (proposed): the newest version gets all
repairs, and the last one with the X before it gets those of security for a year.

### Which systems

| Systems | Promise |
| ------- | ------- |
| Linux and Windows on x86-64, Linux on 64-bit ARM, macOS on Apple's processors | Every change is tested there before it goes in. What does not work is in [known issues](../agents/known-issues.md) |
| JavaScript in Node and browsers | The same for the language and what of the library needs no system |
| Others, through C | It should work, and nobody tests it |

### 1.0

It can come when every line of [production.md](../production.md) that is marked *needed for 1.0* is
true, and a version with nothing left to remove has been out for a month without a change that breaks
programs. The maintainer decides whether and when.

## How it is held to

- The specification has a name for each rule, and tests carry that name. The suite `spec` fails when
  a rule has no test and does not say why.
- **The programs of old versions stay.** `tests/kept/` has those that tested each released version, as they were.
  The suite `kept` runs them with the toolchain of today. Whatever comes out differently has to stand in
  a list beside them with the reason, and that list is what the changelog says about breaking programs.
  A release adds its own.
- **So do the names.** `tests/kept/names.txt` lists the options, the builtins, the kinds of errors and what is public
  in `std/`, with parameters, defaults and types, as the last version had them. The same suite fails when one is gone or
  would refuse a call that it took. From the version on that has arguments with names
  ([86](README.md)), another name of a parameter counts too.

## Why not something else

- **Editions**, as Rust has them: a file says which version of the language it is written in, and all of
  them work together. That is the way to change words of the language after 1.0 without breaking
  anybody. It also means a compiler that knows all of them for ever. Rule 1 has been enough for everything
  that was planned so far. The first line `;;;omg` is there if it stops being enough.
- **Promises only from 1.0 on.** Then nobody would use it before, and nobody would find what is wrong
  with it.
- **Never breaking anything, already now.** Some things are known to be wrong
  ([the list](../production.md#what-should-change-before-10)), and they would stay for ever.

## Consequences

- Threads that change what programs see write down whether it can break one, and the changelog has it.
- `omg --check` reads the marks ([`src/outdated.omg`](../../src/outdated.omg)), at the top level of modules: which class an object has is not
  known for certain, so methods and fields are not looked at. The language server has to learn it (part of L68).
- Whoever takes something out of `std/` before 1.0 is wrong, even when nothing in this repository uses it.
