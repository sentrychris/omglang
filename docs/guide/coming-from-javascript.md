# Coming from JavaScript

Braces, `? :`, `??`, objects with dots, closures: a good part of OMG looks like what you know.
This page is about what does not.

```omg
;;;omg
import "std/list" as list

alloc songs := [
    {title: "So What", minutes: 9.4},
    {title: "Naima", minutes: 4.4},
    {title: "Take Five", minutes: 5.4}
]

alloc short := [s for s in songs if s.minutes < 6]
for s in list.sort_on(short, proc(s) { return s.title }) {
    emit f"{s.title}: {s.minutes:.1}"
}
```

```output
Naima: 4.4
Take Five: 5.4
```

## Written differently

| JavaScript | OMG |
| --- | --- |
| `let x = 1; x = 2;` | `alloc x := 1`, then `x := 2`; no semicolons |
| `function f(a, b = 2) { }` | `proc f(a, b := 2) { }` |
| `x => x + 1` | `proc(x) { return x + 1 }` |
| `if (a) { } else if (b) { }` | `if a { } elif b { }` |
| `while (c) { }` | `loop c { }` |
| `for (let i = 0; i < 5; i++) { }` | `for i in 0..5 { }` |
| `for (const x of xs) { }` | `for x in xs { }` |
| `function* f() { yield 1 }`, `g.next().value` | `proc f() { yield 1 }`, `g.next()`, which is `none` at the end |
| `for (const [k, v] of Object.entries(o)) { }` | `for k, v in o { }` |
| `switch (x) { case 1: ...; break; default: ... }` | `match x { case 1 { ... } else { ... } }` |
| `switch (true) { case x < 0: ...; break }` | `match x { case < 0 { ... } }` |
| `!a`, `a && b`, `a \|\| b` | `not a`, `a and b`, `a or b` |
| `===`, `!==` | `==`, `!=` |
| `i++` | `i += 1` |
| `` `Hi ${name}` `` | `f"Hi {name}"` |
| `'text'` | `"text"` |
| `console.log(x)` | `emit x` |
| `console.error(x)` | `cli.warn(text)`, of `std/cli` |
| `null`, `undefined` | `none` |
| `const [a, b] = pair`, `const [first, ...rest] = xs` | `alloc [a, b] := pair`, `alloc [first, *rest] := xs` |
| `const {name, age: years} = person` | `alloc {name, age as years} := person`; a field that is missing is an error |
| `[...a, ...b]`, `{...a, x: 1}` | `[*a, *b]`, `{**a, x: 1}` |
| `{name, age}` | `{name: name, age: age}` |
| `{[key]: 1}` | `{[key]: 1}` |
| `throw new Error("no")` | `raise("no")`, or `raise("ValueError", "no")` |
| `try { } catch (e) { } finally { }` | `try { } except e { } finally { }` |
| `import * as util from "./util.js"` | `import "util.omg" as util` |
| `class B extends A { constructor(x) { } }` | `class B extends A { proc init(x) { } }`, with `self` for `this` |
| `new A(1)` | `A(1)` |
| `x instanceof A` | `x is A` |
| `e.stack` | `traceback()` |
| `process.argv.slice(2)` | `args[1:]` |
| `test("adds", () => { expect(f(1)).toBe(2) })` | `proc test_adds() { test.eq(f(1), 2) }` of `std/test` |
| `// ...` | `# ...` |

## Values have no methods

Only dicts, objects and modules have something behind a dot:

| JavaScript | OMG |
| --- | --- |
| `xs.length`, `s.length` | `length(xs)`, `length(s)` |
| `xs.push(x)`, `xs.pop()` | `append(xs, x)`, `list_pop(xs)` |
| `xs.map(f)`, `xs.filter(f)` | `[f(x) for x in xs]`, `[x for x in xs if f(x)]` |
| `xs.reduce(f, 0)`, `xs.find(f)`, `xs.some(f)` | `list.reduce(xs, 0, f)`, `list.find(xs, f)`, `list.any(xs, f)` |
| `xs.sort((a, b) => a - b)`, `xs.reverse()` | `list.sort(xs)`, `list.reverse(xs)`, which give a new list |
| `xs.slice(1, 3)`, `xs.at(-1)` | `xs[1:3]`, `xs[-1]` |
| `xs.includes(x)`, `s.includes(x)`, `k in o` | `x in xs`, `x in s`, `k in o` |
| `xs.join(", ")`, `s.split(",")` | `list_join(xs, ", ")`, `str.split(s, ",")` |
| `s.trim()`, `s.toUpperCase()`, `s.repeat(3)` | `str.trim(s)`, `str.upper(s)`, `str.repeat(s, 3)` |
| `new Set(xs)`, `new Map()` | `set.from_list(xs)`, `{}` |
| `Object.keys(o)`, `delete o.k` | `dict_keys(o)`, `dict_delete(o, "k")` |
| `JSON.parse(t)`, `JSON.stringify(v)` | `json.parse(t)`, `json.stringify(v)` |
| `JSON.stringify(v, null, 2)` | `json.pretty(v)` |
| `new Date().toISOString()` | `time.iso(time_ms())` |
| `parseInt(t)` | `int(t)`, or `str.to_int(t)`, which gives `none` for what is no number |
| `x.toFixed(2)` | `f"{x:.2}"` |
| `setTimeout(f, 100)` | `sleep_ms(100)`, and go on |
| `await (await fetch(url)).json()` | `fetch.get(url).json()`, of [`std/fetch`](10-from-the-web.md) |
| `await Promise.all(xs.map(f))` | `tasks.map(xs, f)`, of [`std/tasks`](10-from-the-web.md#many-at-once) |

`str`, `list`, `set`, `json` and `time` are modules: `import "std/str" as str`. If you forget and
write `s.toUpperCase()`, the message says how it is written here.

## What surprises

```omg
;;;omg
emit [1, 2] == [1, 2]           # true
emit {a: 1} == {a: 1}           # true
emit 7 / 2                      # 3.5
emit 7 // 2                     # 3
emit 6 / 2                      # 3.0
emit 0 or "nothing"             # true
emit [3, 20, 100] == [100, 20, 3]       # false
```

- **What is not there is an error.** `o.nam` for a key that `o` does not have is a KeyError and
  not `undefined`, and `xs[9]` in a short list is an IndexError. `o.nam ?? "nobody"` and
  `xs[9] ?? 0` take the other value then; only the last step may be missing, as if it were
  `o?.nam`.
- In place of a last parameter with options there are arguments with names: `resize(photo, sharp: false)` for
  `proc resize(photo, width := 800, sharp := true)`. A misspelt one is an error.
- **`==` compares what is inside**, for lists and dicts too, and never turns a text into a
  number: `1 == "1"` is false. No operator does: `"6" / 2` is a TypeError, `int("6") / 2` is 3.0.
- `and` and `or` give `true` or `false`, not one of the values. For a default there is `??`.
- `[]` and `{}` count as false, like `0`, `""` and `none`.
- Whole numbers and those with a fraction are two kinds. Whole ones are exact up to 64 bits.
- Sorting sorts numbers as numbers.
- **Nothing is asynchronous.** A proc that reads a file or fetches a page returns when it is
  done, and the next line has the result. No `await`, no callbacks. What should wait beside each
  other goes into [tasks](10-from-the-web.md#many-at-once).
- A line ends a statement, unless it ends with an operator or a parenthesis is open.

## And what is better

- `omg --build program.omg program` makes one file that runs without Node, on a computer that
  has nothing of it.
- A misspelt name, or a call with a wrong number of values, is an error before the program begins. `omg --check`
  finds fields that are not there and wrong kinds of values in the whole program, and types may be written where
  you want them. They are tested when the program runs, too.
- One program is everything: `--fmt` is what gofmt is for Go, `--test` a test runner, `--profile` a
  profiler, [`omg-pkg`](../13-packages.md) is npm.
- `omg --emit-js program.omg program.js` turns your program into JavaScript when you need it in
  a page.

Go on with [a tool for the command line](07-command-line-tool.md), and look into
[the library](../std/README.md).
