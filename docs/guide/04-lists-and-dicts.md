# 4. Lists and dicts

## Lists

A list holds any number of values, in their order:

```omg
;;;omg
alloc shopping := ["milk", "bread", "apples"]

emit shopping[0]                # milk
emit shopping[-1]               # apples
emit length(shopping)           # 3
emit "bread" in shopping        # true

append(shopping, "tea")
shopping[1] := "rolls"
emit shopping                   # ["milk", "rolls", "apples", "tea"]
```

As with texts, the first place is 0 and `-1` is the last one, and `shopping[1:3]` is a new
list with the places 1 and 2. A place that there is not is an error.

Inside a list `emit` shows a text in quotes, as it is written in a program, so that `"1"` and
`1` can be told apart. For somebody who reads the output, put the texts together with something
between them:

```omg
;;;omg
emit list_join(["milk", "rolls", "tea"], ", ")   # milk, rolls, tea
```

What else there is to do with lists is in [`std/list`](../std/list.md):

```omg
;;;omg
import "std/list" as list

alloc numbers := [5, 3, 8, 1]
emit list.sort(numbers)                         # [1, 3, 5, 8]
emit list.sort(numbers, true)                   # [8, 5, 3, 1]
emit list.sum(numbers)                          # 17
emit list.max(numbers)                       # 8
emit list.reverse(numbers)                      # [1, 8, 3, 5]
emit numbers                                    # [5, 3, 8, 1]
emit list_join(["a", "b", "c"], " + ")          # a + b + c
```

These give a new list, and leave the old one as it was.

## A list out of a list

Do the same with each item, or keep some of them, in one line:

```omg
;;;omg
alloc prices := [4.0, 12.5, 30.0]
emit [p * 1.19 for p in prices if p > 10]       # [14.875, 35.699999999999996]
emit [f"{p:.2}" for p in prices]                # ["4.00", "12.50", "30.00"]
emit [n * n for n in 1..=5]                     # [1, 4, 9, 16, 25]
```

## Dicts

A dict finds a value by a name, its key:

```omg
;;;omg
alloc stock := {apples: 12, pears: 0, "sour cherries": 40}

emit stock.apples                       # 12
emit stock["sour cherries"]             # 40

stock.plums := 7
stock.apples -= 2
emit stock                              # {apples: 10, pears: 0, "sour cherries": 40, plums: 7}
emit "plums" in stock                   # true
emit length(stock)                      # 4
```

`stock.apples` and `stock["apples"]` are the same. The form with brackets is for a key that
is not a single word, or that is itself in a variable: `stock[fruit]`. The same brackets stand
in a new dict: `{[fruit]: 12}`. Keys are always texts, and stay in the order in which they came.

A key that is not there is an error, and so is a place behind the end of a list. When it is all
right that nothing is there, say behind `??` what to take instead:

```omg
;;;omg
alloc stock := {apples: 12}
emit stock.kiwis ?? 0                   # 0
emit stock.apples ?? 0                  # 12

alloc queue := ["Ada", "Bo"]
emit queue[2] ?? "nobody"               # nobody
```

With two names, `for` goes through the keys and what belongs to them:

```omg
;;;omg
alloc stock := {apples: 12, pears: 0, plums: 7}
for fruit, count in stock {
    if count == 0 { emit f"There are no {fruit}." }
}
dict_delete(stock, "pears")
emit dict_keys(stock)                   # ["apples", "plums"]
```

## Counting words

The two together are good for most things. How often does each word come in a text?

```omg
;;;omg
import "std/dict" as dict
import "std/str" as str

alloc text := "the cat and the dog and the bird"
alloc counts := {}
for word in str.words(text) {
    counts[word] := (counts[word] ?? 0) + 1
}
for word, n in dict.sort(counts, proc(word, n) { return -n }) {
    if n > 1 { emit f"{word:<6}{n}" }
}
```

```output
the   3
and   2
```

(`dict.sort` puts the largest number first here. How a `proc` works is on the next page. And
this very thing is there already: `list.tally(str.words(text))`.)

## Lists of dicts

Things that have several values each are dicts in a list:

```omg
;;;omg
import "std/list" as list
import "std/term" as term

alloc albums := [
    {title: "Kind of Blue", by: "Miles Davis", year: 1959},
    {title: "Blue Train", by: "John Coltrane", year: 1958},
    {title: "Time Out", by: "Dave Brubeck", year: 1959}
]

for a in list.sort_on(albums, proc(a) { return a.title }) {
    emit f"{a.title}, {a.year}"
}

alloc by_year := list.group_by(albums, proc(a) { return a.year })
emit length(by_year["1959"])            # 2

emit term.table([["Title", "By"]] + [[a.title, a.by] for a in albums], {head: true})
```

```output
Blue Train, 1958
Kind of Blue, 1959
Time Out, 1959
2
Title         By
Kind of Blue  Miles Davis
Blue Train    John Coltrane
Time Out      Dave Brubeck
```

## Taking things apart

A name for each part of a list or a dict saves many lines that only fetch something:

```omg
;;;omg
alloc albums := [
    {title: "Kind of Blue", by: "Miles Davis", year: 1959},
    {title: "Blue Train", by: "John Coltrane", year: 1958}
]

for {title, by as who} in albums {
    emit f"{title} is by {who}"
}

alloc [first, *rest] := ["buy", "milk", "bread"]
emit f"{first}: {rest}"
```

```output
Kind of Blue is by Miles Davis
Blue Train is by John Coltrane
buy: ["milk", "bread"]
```

In `{ }` stand the names of the fields. A dict may have more of them than that, and `as` gives one another
name. In `[ ]` there is a name for each item, and the one with the `*` takes the items that the others leave.

A `case` can ask in this way how something is made, when things of several kinds arrive in one list:

```omg
;;;omg
alloc total := 0
for entry in [{kind: "sale", price: 12}, {kind: "return", price: 4}, "closed", ["sale", 3, 5]] {
    match entry {
        case alloc {kind: "sale", price} { total += price }
        case alloc {kind: "return", price} { total -= price }
        case alloc ["sale", count: Int, each: Int] { total += count * each }
        else { emit f"What is {entry}?" }
    }
}
emit total
```

```output
What is closed?
23
```

## The same list twice

A list or a dict in a variable is not a copy. Two names can mean the same one:

```omg
;;;omg
alloc a := [1, 2]
alloc b := a
append(b, 3)
emit a                          # [1, 2, 3]

alloc c := a[:]
append(c, 4)
emit a                          # [1, 2, 3]
emit {**{x: 1}, y: 2}           # {x: 1, y: 2}
```

`a[:]` is a new list with the same items, and `{**d}` a new dict with what is in `d`.

## Try it yourself

`alloc marks := {Ada: [1, 2, 1], Bo: [3, 2], Cy: [2, 2, 4]}` has the marks of three pupils.
Print the average of each, with one digit behind the point, the best (lowest) one first.

<details>
<summary>An answer</summary>

```omg
;;;omg
import "std/dict" as dict
import "std/math" as math

alloc marks := {Ada: [1, 2, 1], Bo: [3, 2], Cy: [2, 2, 4]}
alloc averages := {name: math.mean(m) for name, m in marks}
for name, average in dict.sort(averages, proc(name, average) { return average }) {
    emit f"{name}: {average:.1}"
}
```

```output
Ada: 1.3
Bo: 2.5
Cy: 2.7
```

</details>

Next: [procs and modules](05-procs-and-modules.md)
