# 5. Procs and modules

## A proc

A proc is a piece of a program with a name. It is given values, and gives one back:

```omg
;;;omg
proc area(width, height) {
    return width * height
}

emit area(3, 4)                 # 12
emit area(10, 0.5)              # 5.0
```

`width` and `height` are its parameters. `return` ends it, and what stands behind it is what
the call gives. A proc without `return` gives `none`; it is there for what it does:

```omg
;;;omg
proc greet(name, greeting := "Hello") {
    emit f"{greeting}, {name}!"
}

greet("Ada")
greet("Bo", "Good evening")
```

```output
Hello, Ada!
Good evening, Bo!
```

A parameter can have a value for when it is left out. Those that have one come last.

A call can say which parameter a value is for. That helps whoever reads it, and lets you leave
out what stands in between:

```omg
;;;omg
proc price(amount, tax := 20, currency := "EUR") {
    return f"{amount + amount * tax / 100} {currency}"
}

emit price(100, currency: "GBP")    # 120.0 GBP
```

Write a proc when you are about to write the same lines a second time, or when a few lines do
something that has a name. A comment above it says what the name does not.

## What belongs to a proc

A variable that is made in a proc is there for this one call, and nobody outside can see it.
The variables of the file can be used in each of its procs:

```omg
;;;omg
alloc sold := 0

proc sell(count) {
    alloc price := count * 3        # only in here
    sold += count                   # the one from above
    return price
}

emit sell(2) + sell(5)          # 21
emit sold                       # 7
```

A program is easier to follow when its procs are given what they need and return what they
found, and only few of them change a variable of the file.

## Procs as values

A proc can be put into a variable and handed to another one. That is how you tell `sort_on`
by what to sort:

```omg
;;;omg
import "std/list" as list

proc last_letter(word) { return word[-1] }

alloc words := ["pear", "fig", "banana"]
emit list.sort_on(words, last_letter)                       # ["banana", "fig", "pear"]
emit list.sort_on(words, proc(word) { return word[1] })     # ["banana", "pear", "fig"]
emit list.sort_on(words, length)                            # ["fig", "pear", "banana"]
```

The second one has no name, because it is used only here. The third is a builtin: its name
is a proc like any other.

A proc that is made inside another one keeps the variables around it:

```omg
;;;omg
proc counter() {
    alloc n := 0
    return proc() {
        n += 1
        return n
    }
}

alloc next := counter()
next()
next()
emit next()                     # 3
```

With `|>` the value on the left is given to the proc on the right, so that several steps
stand in the order in which they happen:

```omg
;;;omg
import "std/str" as str

emit "  Hello World " |> str.trim |> str.lower |> str.replace(" ", "-")      # hello-world
```

## Saying what is wanted

You can write what kind of value a parameter takes, and what the proc gives. It is never
needed. It tells whoever reads the program, and a wrong value is found where it comes in:

<!-- omg: wrong -->
```omg
;;;omg
proc area(width: Int | Float, height: Int | Float): Int | Float {
    return width * height
}
emit area("3", 4)
```

`omg --check` finds the mistake in the last line without running the program. The kinds are
`Int`, `Float`, `String`, `Bool`, `List`, `Dict` and `Proc`; `[Int]` is a list of whole
numbers, `Int?` is one or `none`, and `Int | Float` one or the other.

## Modules

`import` makes the procs of another file available. A name with `std/` in front is a module
of the library:

```omg
;;;omg
import "std/random" as random
import "std/time" as time

alloc die := random.Source(6)                                   # each run throws the same
emit die.between(1, 6) in 1..=6                                 # true
emit time.days_between(time.date(2026, 1, 1), time.date(2026, 12, 25))      # 358
```

[All of them are here](../std/README.md). It is worth reading that page once: what a program
needs is often there already. `omg --doc time` lists what is in one, and `omg --doc days` everything that
has to do with days.

Your own files are modules as well. Here is one:

<!-- file: shapes.omg -->
```omg
;;;omg
import "std/math" as math

# How large a circle is.
proc circle(radius) { return math.PI * radius ** 2 }

proc square(side) { return side * side }
```

And here a program in the same folder that uses it:

<!-- file: garden.omg -->
```omg
;;;omg
import "shapes.omg" as shapes

emit f"{shapes.circle(2) + shapes.square(3):.1} square metres"     # 21.6 square metres
```

A comment right above a proc says what it is for, to whoever reads the file and to whoever asks:

```console
$ omg --doc shapes.omg circle
shapes.circle(radius)

  How large a circle is.

  import "shapes.omg" as shapes        # line 5
```

The path is seen from the file that has the `import` in it. The name behind `as` is yours to
choose. Who imports a file can use everything in it that has a name; one that begins with `_`
says that it is not meant for others.

## Try it yourself

Write a proc `initials(name)` that gives `"A. L."` for `"Ada Lovelace"`, and works for names
of one or of four words too.

<details>
<summary>An answer</summary>

```omg
;;;omg
import "std/str" as str

proc initials(name) {
    return list_join([str.upper(word[0]) + "." for word in str.words(name)], " ")
}

emit initials("Ada Lovelace")               # A. L.
emit initials("cher")                       # C.
```

</details>

Next: [when things go wrong](06-when-things-go-wrong.md)
