<!-- Made from std/set.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/set

Sets: things without an order that matters, each at most once.

```omg
import "std/set" as set

alloc seen := set.from_list(["a", "b", "a"])
seen.size()                                # 2
seen.has("a")                              # true
```

A set holds texts, numbers, true, false and none, and finds each at once, however many
there are. `1`, `1.0`, `"1"` and `true` are different things in it. They come out in the
order in which they were put in. For texts alone, a dict does as well: `seen[word] := true`.

| | |
| --- | --- |
| [`make`](#make) | An empty set. |
| [`from_list`](#from_list) | A set of all that is in a list. |

## make

```omg
set.make(): Dict
```

An empty set. It is a dict with these procs:

- `add(v)`: put something in; false if it was there already
- `remove(v)`: take it out; false if it was not there
- `has(v)`: is it there?
- `size()`, `is_empty()`, `clear()`
- `to_list()`: all that is in it
- `union(other)`: a new set with what is in one of them or in both
- `intersect(other)`: with what is in both
- `diff(other)`: with what is in this one only
- `sym_diff(other)`: with what is in one of them, but not in both
- `is_subset(other)`, `is_superset(other)`: is all of this one in the other, or the other way?
- `is_disjoint(other)`: have they nothing in common?

An example:

```omg
alloc s := set.make()
s.add("ada")                               # true
s.add("ada")                               # false
s.remove("bo")                             # false
s.to_list()                                # ["ada"]
```

## from_list

```omg
set.from_list(xs: List): Dict
```

A set of all that is in a list.

```omg
alloc a := set.from_list([1, 2, 3])
alloc b := set.from_list([3, 4])
a.union(b).to_list()                       # [1, 2, 3, 4]
a.intersect(b).to_list()                   # [3]
a.diff(b).to_list()                        # [1, 2]
```
