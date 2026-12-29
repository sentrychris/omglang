<!-- Made from std/list.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/list

Searching, sorting and rebuilding lists.

```omg
import "std/list" as list
```

All but `insert` and `remove` leave the list they are given as it is and give a new
one back. What is built into the language is not here: `length(xs)`, `append(xs, x)`,
`list_pop(xs)`, `xs[2:5]`, `x in xs`, `a + b`, and `[x * 2 for x in xs if x > 0]`.

| | |
| --- | --- |
| [`map`](#map) | What `fn` makes of each item. |
| [`filter`](#filter) | The items that `fn` says true to. |
| [`reduce`](#reduce) | One value out of many: `fn` gets what there is so far, `init` at first, and the next item, and returns what there is then. |
| [`any`](#any) | Does `fn` say true to at least one item? |
| [`all`](#all) | Does `fn` say true to every item? |
| [`find`](#find) | The first item that `fn` says true to, or `none`. |
| [`find_index`](#find_index) | Where the first item is that `fn` says true to, or -1. |
| [`contains`](#contains) | Is there an item equal to `val`? |
| [`index_of`](#index_of) | Where the first item equal to `val` is, or -1. |
| [`count`](#count) | How many items are equal to `val`. |
| [`tally`](#tally) | How often each item is there, as a dict. |
| [`partition`](#partition) | Two lists: the items that `fn` says true to, and the others. |
| [`copy`](#copy) | A list of its own with the same items, as `xs[:]`. |
| [`reverse`](#reverse) | The items from the last to the first. |
| [`concat`](#concat) | The items of both, as `a + b`. |
| [`flatten`](#flatten) | Lists in the list are replaced by their items, one level deep. |
| [`chunk`](#chunk) | Pieces of `size` items each; the last one may have fewer. |
| [`zip`](#zip) | Pairs of the items at the same place in two lists, as far as the shorter one goes. |
| [`enumerate`](#enumerate) | Pairs of a place and the item there. |
| [`take`](#take) | The first `n` items, or all if there are fewer. |
| [`drop`](#drop) | All but the first `n` items. |
| [`get`](#get) | The item at `i`, or `otherwise` if the list is not that long. |
| [`insert`](#insert) | Put `item` into the list itself, so that it is at `i` and what was there comes after it. |
| [`remove`](#remove) | Take the first item that is equal to `item` out of the list itself, and say whether there was one. |
| [`unique`](#unique) | Each item once, where it comes first. |
| [`range`](#range) | The whole numbers from `start` up to `stop`, without that one, in steps. |
| [`sum`](#sum) | All items added up, and 0 for an empty list. |
| [`min`](#min) | The least item. |
| [`max`](#max) | The greatest item. |
| [`min_val`](#min_val) | The same as `min`. |
| [`max_val`](#max_val) | The same as `max`. |
| [`min_on`](#min_on) | The item for which `key_fn` gives the least. |
| [`max_on`](#max_on) | The item for which `key_fn` gives the most. |
| [`sort`](#sort) | The items in order, the smallest first, or the greatest first if `down` is true. |
| [`sort_on`](#sort_on) | The items in the order of what `key_fn` gives for each: numbers, texts, or lists of those, of which the second counts when the first are equal. |
| [`sort_by`](#sort_by) | The items in the order that `cmp_fn(a, b)` says. |
| [`binary_search`](#binary_search) | Where `target` is in a list that is sorted already, or -1. |
| [`group_by`](#group_by) | The items in groups: a dict in which each list has the items for which `key_fn` gave the same. |

## map

```omg
list.map(xs: List, fn: Proc | Dict): List
```

What `fn` makes of each item. `[fn(x) for x in xs]` is the same.

```omg
list.map([1, 2, 3], proc(x) { return x * x })        # [1, 4, 9]
```

## filter

```omg
list.filter(xs: List, fn: Proc | Dict): List
```

The items that `fn` says true to. `[x for x in xs if fn(x)]` is the same.

```omg
list.filter([1, 2, 3, 4], proc(x) { return x % 2 == 0 })     # [2, 4]
```

## reduce

```omg
list.reduce(xs: List, init, fn: Proc | Dict)
```

One value out of many: `fn` gets what there is so far, `init` at first, and the next
item, and returns what there is then.

```omg
list.reduce([2, 3, 4], 1, proc(so_far, x) { return so_far * x })     # 24
```

## any

```omg
list.any(xs: List, fn: Proc | Dict): Bool
```

Does `fn` say true to at least one item?

```omg
list.any([1, 5, 9], proc(x) { return x > 8 })        # true
```

## all

```omg
list.all(xs: List, fn: Proc | Dict): Bool
```

Does `fn` say true to every item? Of an empty list that is true.

```omg
list.all([1, 5, 9], proc(x) { return x > 8 })        # false
```

## find

```omg
list.find(xs: List, fn: Proc | Dict)
```

The first item that `fn` says true to, or `none`.

```omg
list.find(["ant", "bee", "cow"], proc(w) { return w > "b" })     # "bee"
```

## find_index

```omg
list.find_index(xs: List, fn: Proc | Dict): Int
```

Where the first item is that `fn` says true to, or -1.

```omg
list.find_index(["ant", "bee"], proc(w) { return w > "b" })      # 1
```

## contains

```omg
list.contains(xs: List, val): Bool
```

Is there an item equal to `val`? The same as `val in xs`.

```omg
list.contains([1, 2, 3], 2)            # true
```

## index_of

```omg
list.index_of(xs: List, val): Int
```

Where the first item equal to `val` is, or -1.

```omg
list.index_of(["a", "b", "c"], "c")    # 2
```

## count

```omg
list.count(xs: List, val): Int
```

How many items are equal to `val`.

```omg
list.count([1, 2, 1, 1], 1)            # 3
```

## tally

```omg
list.tally(xs: List): {Int}
```

How often each item is there, as a dict. Keys of a dict are texts.

```omg
list.tally(["x", "o", "x"])            # {x: 2, o: 1}
```

## partition

```omg
list.partition(xs: List, fn: Proc | Dict): [List]
```

Two lists: the items that `fn` says true to, and the others.

```omg
list.partition([1, 2, 3, 4, 5], proc(x) { return x > 3 })      # [[4, 5], [1, 2, 3]]
```

## copy

```omg
list.copy(xs: List): List
```

A list of its own with the same items, as `xs[:]`. (`alloc b := a` gives the same
list a second name.)

```omg
list.copy([1, 2])                      # [1, 2]
```

## reverse

```omg
list.reverse(xs: List): List
```

The items from the last to the first.

```omg
list.reverse([1, 2, 3])                # [3, 2, 1]
```

## concat

```omg
list.concat(a: List, b: List): List
```

The items of both, as `a + b`.

```omg
list.concat([1, 2], [3])               # [1, 2, 3]
```

## flatten

```omg
list.flatten(xs: List): List
```

Lists in the list are replaced by their items, one level deep.

```omg
list.flatten([1, [2, 3], [4, [5]]])    # [1, 2, 3, 4, [5]]
```

## chunk

```omg
list.chunk(xs: List, size: Int): [List]
```

Pieces of `size` items each; the last one may have fewer.

```omg
list.chunk([1, 2, 3, 4, 5], 2)         # [[1, 2], [3, 4], [5]]
```

## zip

```omg
list.zip(a: List, b: List): [List]
```

Pairs of the items at the same place in two lists, as far as the shorter one goes.

```omg
list.zip(["a", "b"], [1, 2])           # [["a", 1], ["b", 2]]
```

## enumerate

```omg
list.enumerate(xs: List): [List]
```

Pairs of a place and the item there. `for i, x in xs` goes through them without a
new list.

```omg
list.enumerate(["a", "b"])             # [[0, "a"], [1, "b"]]
```

## take

```omg
list.take(xs: List, n: Int): List
```

The first `n` items, or all if there are fewer.

```omg
list.take([5, 6, 7, 8], 2)             # [5, 6]
```

## drop

```omg
list.drop(xs: List, n: Int): List
```

All but the first `n` items.

```omg
list.drop([5, 6, 7, 8], 2)             # [7, 8]
```

## get

```omg
list.get(xs: List, i: Int, otherwise := none)
```

The item at `i`, or `otherwise` if the list is not that long. `xs[i]` raises an
IndexError in place of that. Below zero it counts from the end.

```omg
list.get(["prog", "in.txt"], 1, "-")       # "in.txt"
list.get(["prog"], 1, "-")                 # "-"
```

## insert

```omg
list.insert(xs: List, i: Int, item)
```

Put `item` into the list itself, so that it is at `i` and what was there comes after
it. At the length of the list it is the last one.

```omg
alloc xs := ["a", "c"]
list.insert(xs, 1, "b")
xs                                     # ["a", "b", "c"]
```

## remove

```omg
list.remove(xs: List, item): Bool
```

Take the first item that is equal to `item` out of the list itself, and say whether
there was one. `list_pop(xs, i)` takes out what is at `i`.

```omg
alloc guests := ["Ada", "Bo", "Cy"]
list.remove(guests, "Bo")              # true
guests                                 # ["Ada", "Cy"]
```

## unique

```omg
list.unique(xs: List): List
```

Each item once, where it comes first. Dicts with as many entries are compared one with
the other, which takes long for many thousands of them.

```omg
list.unique([3, 1, 3, 2, 1])           # [3, 1, 2]
```

## range

```omg
list.range(start: Int, stop: Int, step: Int := 1): [Int]
```

The whole numbers from `start` up to `stop`, without that one, in steps. Without a
step `start..stop` does it. A step below zero counts down.

```omg
list.range(0, 10, 3)                   # [0, 3, 6, 9]
list.range(5, 0, -2)                   # [5, 3, 1]
```

## sum

```omg
list.sum(xs: List)
```

All items added up, and 0 for an empty list.

```omg
list.sum([1, 2, 3.5])                  # 6.5
```

## min

```omg
list.min(xs: List)
```

The least item. An empty list has none, which is a ValueError.

```omg
list.min([4, 2, 7])                # 2
```

## max

```omg
list.max(xs: List)
```

The greatest item.

```omg
list.max([4, 2, 7])                # 7
list.max([])                       # ValueError
```

## min_val

```omg
list.min_val(xs: List)
```

The same as `min`.

Outdated since 0.4.0: use list.min(xs).

## max_val

```omg
list.max_val(xs: List)
```

The same as `max`.

Outdated since 0.4.0: use list.max(xs).

## min_on

```omg
list.min_on(xs: List, key_fn: Proc | Dict)
```

The item for which `key_fn` gives the least. Of several the first; an empty list has
none, which is a ValueError.

```omg
list.min_on(["pear", "fig", "apple"], length)      # "fig"
```

## max_on

```omg
list.max_on(xs: List, key_fn: Proc | Dict)
```

The item for which `key_fn` gives the most. Of several the first; an empty list has none,
which is a ValueError.

```omg
list.max_on(["pear", "fig", "apple"], length)      # "apple"
```

## sort

```omg
list.sort(xs: List, down: Bool := false): List
```

The items in order, the smallest first, or the greatest first if `down` is true.
They have to be all numbers or all texts, or lists of those, of which the second
counts when the first are equal. To sort anything else there is `sort_on`.

```omg
list.sort([3, 1, 2])                   # [1, 2, 3]
list.sort(["pear", "Fig", "apple"])    # ["Fig", "apple", "pear"]
list.sort([3, 1, 2], true)             # [3, 2, 1]
list.sort([1, "one"])                  # TypeError
```

## sort_on

```omg
list.sort_on(xs: List, key_fn: Proc | Dict, down: Bool := false): List
```

The items in the order of what `key_fn` gives for each: numbers, texts, or lists of
those, of which the second counts when the first are equal. Items with equal keys stay
in the order they have. With `down` the greatest comes first.

```omg
alloc people := [{name: "Ada", age: 36}, {name: "Bo", age: 9}, {name: "Cy", age: 36}]
[p.name for p in list.sort_on(people, proc(p) { return p.age })]           # ["Bo", "Ada", "Cy"]
[p.name for p in list.sort_on(people, proc(p) { return p.age }, true)]     # ["Ada", "Cy", "Bo"]
list.sort_on(["bb", "a", "cc", "aa"], proc(w) { return [length(w), w] })
    # ["a", "aa", "bb", "cc"]
```

## sort_by

```omg
list.sort_by(xs: List, cmp_fn: Proc | Dict): List
```

The items in the order that `cmp_fn(a, b)` says. It gives either true when `a` comes
before `b`, or a number: below zero when `a` comes first, above when `b` does, and 0
when they are equal. `sort_on` is shorter where one value decides.

```omg
list.sort_by(["ccc", "a", "bb"], proc(a, b) { return length(a) < length(b) })
    # ["a", "bb", "ccc"]
list.sort_by([1, 3, 2], proc(a, b) { return b - a })     # [3, 2, 1]
```

## binary_search

```omg
list.binary_search(xs: List, target): Int
```

Where `target` is in a list that is sorted already, or -1. In a long one that is
much quicker than `index_of`.

```omg
list.binary_search([10, 20, 30, 40], 30)     # 2
```

## group_by

```omg
list.group_by(xs: List, key_fn: Proc | Dict): {List}
```

The items in groups: a dict in which each list has the items for which `key_fn` gave
the same. Keys of a dict are texts.

```omg
list.group_by(["ant", "bee", "ape"], proc(w) { return w[0] })
    # {a: ["ant", "ape"], b: ["bee"]}
```
