# 3. Decisions and loops

## if

```omg
;;;omg
alloc degrees := 31

if degrees > 30 {
    emit "Stay in the shade."
} elif degrees < 0 {
    emit "Mind the ice."
} else {
    emit "Have a nice day."
}
```

```output
Stay in the shade.
```

What belongs to the `if` stands between `{` and `}`. `elif` asks another question when the
ones before it were answered with no; there can be many of them, or none. `else` is for
everything that is left, and can be left out.

For one of two values there is a short form, a question mark and a colon:

```omg
;;;omg
alloc guests := 1
emit f"{guests} {guests == 1 ? "guest" : "guests"}"      # 1 guest
```

Not only `true` counts as yes. No is `false`, `none`, `0`, `""` and everything else that is
empty, so `if name { ... }` asks whether there is a name.

## match

When one value decides among many ways:

```omg
;;;omg
alloc day := "sat"

match day {
    case "sat", "sun" { emit "open from 10 to 16" }
    case "mon" { emit "closed" }
    else { emit "open from 9 to 18" }
}
```

```output
open from 10 to 16
```

A `case` can also compare. The value of the `match` stands on the left, so nothing is written there, and
an `if` behind it adds a condition:

```omg
;;;omg
alloc hour := 12
alloc sunday := false

match hour {
    case < 9, >= 18 { emit "closed" }
    case in 12..14 if not sunday { emit "lunch" }
    else { emit "open" }
}
```

```output
lunch
```

## for

`for` does something with each of several things. `1..4` are the numbers from 1 on and before
4, and `1..=4` has the 4 as well:

```omg
;;;omg
for n in 1..=4 {
    emit f"{n} times 7 is {n * 7}"
}
```

```output
1 times 7 is 7
2 times 7 is 14
3 times 7 is 21
4 times 7 is 28
```

It also goes through a list, which is the subject of the next page, and through the letters of
a text. With two names, the first one counts from 0:

```omg
;;;omg
for i, colour in ["red", "green", "blue"] {
    emit f"{i + 1}. {colour}"
}
```

```output
1. red
2. green
3. blue
```

## loop

`loop` goes on for as long as something is true:

```omg
;;;omg
alloc money := 1000.0
alloc years := 0
loop money < 2000 {
    money := money * 1.05
    years += 1
}
emit f"At 5 percent it has doubled after {years} years."
```

```output
At 5 percent it has doubled after 15 years.
```

If it never ends, Ctrl-C ends the program.

`break` leaves a loop at once, and `continue` goes on with its next turn. `loop true` with a
`break` inside is for when it is only known in the middle that it is over:

<!-- input: 12 -->
<!-- input: seven -->
<!-- input: 30 -->
<!-- input: -->
```omg
;;;omg
import "std/str" as str
import "std/term" as term

alloc total := 0
loop true {
    alloc typed := term.ask("A number, or nothing to end:")
    if typed == "" { break }
    alloc number := str.to_int(typed)
    if number == none {
        emit f"'{typed}' is no number."
        continue
    }
    total += number
}
emit f"Together: {total}"
```

A conversation with it:

```text
A number, or nothing to end: 12
A number, or nothing to end: seven
'seven' is no number.
A number, or nothing to end: 30
A number, or nothing to end:
Together: 42
```

## A game

Everything so far, in one program. The computer thinks of a number, and you guess it:

<!-- omg: not on a page -->
```omg
;;;omg
import "std/random" as random
import "std/str" as str
import "std/term" as term

alloc secret := random.between(1, 100)
alloc tries := 0

emit "I think of a number from 1 to 100."
loop true {
    alloc guess := str.to_int(term.ask("Your guess:"))
    if guess == none { continue }
    tries += 1
    if guess < secret {
        emit "More."
    } elif guess > secret {
        emit "Less."
    } else {
        break
    }
}
emit f"Yes! You needed {tries} {tries == 1 ? "try" : "tries"}."
```

## Try it yourself

Print the numbers from 1 to 20, but "fizz" in place of those that can be divided by 3, "buzz"
in place of those that can be divided by 5, and "fizzbuzz" for both.

<details>
<summary>An answer</summary>

```omg
;;;omg
for n in 1..=20 {
    if n % 15 == 0 {
        emit "fizzbuzz"
    } elif n % 3 == 0 {
        emit "fizz"
    } elif n % 5 == 0 {
        emit "buzz"
    } else {
        emit n
    }
}
```

</details>

Next: [lists and dicts](04-lists-and-dicts.md)
