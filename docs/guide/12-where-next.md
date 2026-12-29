# 12. Where next

You know enough now for most programs. This page has what is left of the language in short, and
where to read on.

## Classes

When a dict has procs that belong to it, make a class. `self` is the object at hand, and needs
not be named as a parameter:

```omg
;;;omg
class Account {
    alloc balance := 0

    proc init(owner) { self.owner := owner }

    proc pay_in(amount) {
        if amount <= 0 { raise("ValueError", "nothing to pay in") }
        self.balance += amount
    }

    proc text() { return f"{self.owner} has {self.balance}" }
}

class Savings extends Account {
    alloc interest := 0.02

    proc end_of_year() { self.pay_in(round(self.balance * self.interest)) }
}

alloc a := Savings("Ada")
a.pay_in(500)
a.end_of_year()
emit a.text()                   # Ada has 510
emit a is Account               # true
```

`alloc` in a class gives each object a value to begin with, and `init` runs when one is made.
`extends` takes over everything from another class, and `super.text()` calls what a method there
was before. Many OMG programs have no class at all. A dict is enough while it only holds
values.

## Speed

`omg program.omg` turns your program into machine code before it runs, which takes a few
hundredths of a second. When something is slow, ask where the time goes before you change
anything:

<!-- omg: not tested -->
```console
$ omg --profile program.omg
```

It names the procs and the lines that took the most. Usual reasons are `x in list` for a long
list inside a loop (use a dict or [`std/set`](../std/set.md)), and a text that grows letter by
letter (put the pieces into a list, and `list_join` them at the end).

For work that can be shared out, [`std/workers`](../std/workers.md) uses all processors of the
computer: `workers.map(work, items)`.

## Several things at once

A server answers many people, and a program that fetches ten pages need not wait for one after
the other. [`std/tasks`](../std/tasks.md) does that; [the language tour](../03-language-tour.md#several-things-at-once)
shows how.

## Programs of others, in C

[`std/ffi`](../std/ffi.md) calls any library that is written in C, such as SQLite or SDL,
without a compiler.

## Packages

A program that others are to use, or a module, can be a package. `omg-pkg` finds, installs and
publishes them: [Packages](../13-packages.md).

## In a web page

`omg --emit-js program.omg program.js` writes your program as JavaScript, for Node.js or a
browser. The [playground](https://versyx.digital/omglang/playground/) is made that way.

## To read

| | |
| --- | --- |
| [The library](../std/README.md) | Every module, with examples |
| [The language tour](../03-language-tour.md) | All of the language on one page, with the finer points |
| [The exact rules](../agents/language.md) | What is an error, and what comes out, in every case |
| [Traps](../agents/pitfalls.md) | What surprises people who know other languages |
| [`examples/`](../../examples/README.md) | Programs of a hundred lines that do something useful, small ones for one thing each, and games for the terminal |
| [`tools/`](../../tools) | Large ones: a web server, a database, a spreadsheet, an editor, an operating system |
| [How OMG works inside](../02-architecture.md) | It is written in itself, and is not large: a good way to learn how languages are made |

## Ideas

Something small that you need yourself is the best next program. If nothing comes to mind:

- the folders on your disk by their size, the largest first (`files.walk`, `file_size`)
- a program that renames photos to the day on which they were taken (`file_mtime`, `std/time`)
- a quiz that asks words of a language, and those that you did not know more often (`std/random`
  with weights)
- a page that shows what your computer is doing ([the HTTP server](../09-http-server.md),
  `std/process`)
- a game: `examples/games/snake.omg` has 230 lines, and is easy to change

If OMG does something that this guide does not say, or says something that you did not
understand, [tell us](https://github.com/sentrychris/omglang/issues). It is a mistake on our
side.
