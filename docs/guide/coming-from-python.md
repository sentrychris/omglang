# Coming from Python

Much will feel familiar: no types needed, lists and dicts, comprehensions, slices, f-strings,
exceptions, modules. This page is about what is different.

```omg
;;;omg
import "std/str" as str

# Words that come more than once, with how often.
proc repeated(text, least := 2) {
    alloc counts := {}
    for word in str.words(str.lower(text)) {
        counts[word] := (counts[word] ?? 0) + 1
    }
    return {word: n for word, n in counts if n >= least}
}

for word, n in repeated("the cat and the dog") {
    emit f"{word:<5} {n:3}"
}
```

```output
the     2
```

## Written differently

| Python | OMG |
| --- | --- |
| `x = 1` | `alloc x := 1` the first time, then `x := 2` |
| `def f(a, b=2):` | `proc f(a, b := 2) { ... }` |
| `f(1, b=3)` | `f(1, b: 3)` |
| `lambda x: x + 1` | `proc(x) { return x + 1 }` |
| `while c:` | `loop c { ... }` |
| `for i in range(5):` | `for i in 0..5 { ... }` |
| `for i, x in enumerate(xs):` | `for i, x in xs { ... }` |
| `for k, v in d.items():` | `for k, v in d { ... }` |
| `if a: ... elif b: ... else: ...` | the same words, with `{ }` |
| `a if c else b` | `c ? a : b` |
| `match x: case 1: ... case _: ...` | `match x { case 1 { ... } else { ... } }` |
| `case n if n < 0:` | `case < 0 { ... }`; any condition stands behind the value, `case 1 if ready { ... }` |
| `case ["go", x]:`, `case {"kind": "circle", "r": r}:` | `case alloc ["go", x] { ... }`, `case alloc {kind: "circle", r} { ... }` |
| `first, *rest = xs` | `alloc [first, *rest] := xs` |
| `print(x)` | `emit x` |
| `print(x, file=sys.stderr)` | `cli.warn(text)`, of `std/cli` |
| `input("Name? ")` | `term.ask("Name?")` of `std/term` |
| `None`, `True`, `False` | `none`, `true`, `false` |
| `len(x)`, `ord(c)` | `length(x)`, `ascii(c)` |
| `str(x)` | `"" + x`, or `f"{x}"` |
| `repr(text)` | `str.quoted(text)` of `std/str`; inside a list, texts have their quotes, as in Python |
| `"%s: %d" % (a, b)`, `"{}: {}".format(a, b)` | `f"{a}: {b}"` |
| `f"{x:.2f}"`, `f"{n:,}"` | `f"{x:.2}"`, `f"{n:,}"` |
| `[*a, *b]`, `{**a, **b}` | the same |
| `try: ... except ValueError as e:` | `try { ... } except e: ValueError { ... }` |
| `raise ValueError("no")` | `raise("ValueError", "no")` |
| `assert x > 0` | `facts x > 0` |
| `if __name__ == "__main__": main()` | `main()`, as the last line. An import runs all lines of a file, so what others import has [a file of its own](13-project.md) |
| `import json` | `import "std/json" as json` |
| `class B(A):` and `self` in each method | `class B extends A { ... }`; `self` is there without being named |
| `def __init__(self, x):` | `proc init(x) { ... }` |
| `__str__`, `__add__`, `__lt__` | `__str__`, `__add__`, and [`__cmp__`](12-classes.md#objects-with---and-a-text-of-their-own) for all comparisons |
| `isinstance(x, A)` | `x is A` |
| `sys.argv`, `sys.exit(1)` | `args`, `exit(1)` |
| `'text'`, `"""text"""` | `"text"`, which may go over several lines |
| `yield x`, `next(g)`, `next(g, None)` | `yield x`, `g.next()`; there is no `yield from`: `for x in other { yield x }` |
| `with open(p) as f:` | `read_file(p)`, `files.save(p, text)`; else `defer file_close(f)` |
| `traceback.format_exc()` | `traceback()` |
| `def test_x(): assert f(1) == 2` | `proc test_x() { test.eq(f(1), 2) }` of `std/test` |

## Values have no methods

Only dicts, objects and modules have something behind a dot. What are methods in Python are
procs here, of the language or of a module:

| Python | OMG |
| --- | --- |
| `xs.append(x)`, `xs.pop()` | `append(xs, x)`, `list_pop(xs)` |
| `sorted(xs)`, `sorted(xs, key=len)`, `reversed(xs)` | `list.sort(xs)`, `list.sort_on(xs, length)`, `list.reverse(xs)` |
| `[0] * 9`, `"-" * 40` | `list_repeat(0, 9)`, `str.repeat("-", 40)` |
| `sum(xs)`, `min(xs)`, `max(xs)` | `list.sum(xs)`, `list.min(xs)`, `list.max(xs)` |
| `s.split(",")`, `s.split()` | `str.split(s, ",")`, `str.words(s)` |
| `", ".join(xs)` | `list_join(xs, ", ")` |
| `s.strip()`, `s.upper()`, `s.replace(a, b)` | `str.trim(s)`, `str.upper(s)`, `str.replace(s, a, b)` |
| `s.startswith(x)`, `s.find(x)` | `str.starts_with(s, x)`, `str_find(s, x)` |
| `d.get(k)`, `d.get(k, 0)` | `d[k] ?? none`, `d[k] ?? 0` |
| `list(d)`, `del d[k]` | `dict_keys(d)`, `dict_delete(d, k)` |
| `Counter(xs)`, `set(xs)` | `list.tally(xs)`, `set.from_list(xs)` |
| `json.dumps(v, indent=2)` | `json.pretty(v)` |
| `datetime.now().strftime("%Y-%m-%d")` | `time.format(time_ms(), "%Y-%m-%d")` |
| `subprocess.run(["ls", "-l"], capture_output=True)` | `process.run(["ls", "-l"])` |
| `requests.get(url).json()` | `fetch.get(url).json()`, of [`std/fetch`](10-from-the-web.md) |
| `await asyncio.gather(*[f(x) for x in xs])` | `tasks.map(xs, f)`, of [`std/tasks`](10-from-the-web.md#many-at-once); there is no `async` |

`str`, `list`, `set`, `json`, `time` and `process` are modules: `import "std/str" as str`. If you
forget and write `s.upper()`, the message says how it is written here.

## What surprises

```omg
;;;omg
emit "1" + 1                    # 11
emit 7 / 2                      # 3.5
emit 6 / 2                      # 3.0
emit 0 or "nothing"             # true
emit {a: 1}.a                   # 1
emit [1, 2] + [3]               # [1, 2, 3]
emit "ab" in ["ab", "cd"]       # true
```

- `+` with a text makes a text of the other side. All other operators want numbers, and a text is
  none: `"6" / 2` and `"-" * 40` are TypeErrors.
- `and` and `or` give `true` or `false`, not one of the values. For a value in place of `none`
  there is `??`: `name ?? "nobody"`.
- Keys of dicts are texts. `d[1]` and `d["1"]` are the same, and `d.name` is `d["name"]`.
  In `{name: 1}` the key is the text `name`, not what a variable of that name holds: that is `{[name]: 1}`.
- Whole numbers have 64 bits. What does not fit is a ValueError.
- `a < b < c` is an error: write `a < b and b < c`.
- Default values are worked out at each call, so `proc f(xs := [])` gets a new list each
  time. There is no `*args` and no `**options`: take a list or a dict.
- A variable has to be made with `alloc`, so a misspelt name is an error before the program
  begins. In a proc, `total := 1` changes the `total` of the file; there is no `global`.
- A line ends a statement, unless it ends with an operator or a parenthesis is open.
- There are no tuples (use lists: `alloc [a, b] := pair()`), no sets as `{1, 2}`
  ([`std/set`](../std/set.md)), and no decorators. For `with` there is `defer`:
  `defer file_close(f)` behind the line that opens `f`.

## And what is better

- `omg --build program.omg program` makes one file that runs without anything installed.
- It is compiled to machine code: loops over numbers take a fraction of the time.
- `omg --check` finds fields that are not there and wrong kinds of values in the whole program, also
  without types. Types that you do write are tested when the program runs, those of fields too.
- One program is everything: `--fmt` is black, `--test` is pytest, `--profile` a profiler,
  [`omg-pkg`](../13-packages.md) is pip.

Go on with [a tool for the command line](07-command-line-tool.md), and look into
[the library](../std/README.md).
