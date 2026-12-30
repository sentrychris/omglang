<!-- Made from std/heap.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/heap

Queues in which the most urgent comes first, and the largest few of many.

```omg
import "std/heap" as heap

alloc jobs := heap.make_heap(proc(a, b) { return a.at < b.at })
jobs.push({at: 9, what: "call Bo"})
jobs.push({at: 7, what: "coffee"})
jobs.pop().what                            # "coffee"
```

Putting something in and taking the first out take about as long whether there are
ten things in it or a million, which a list that is sorted again each time cannot do.

| | |
| --- | --- |
| [`make_heap`](#make_heap) | An empty queue. |
| [`make_min_heap`](#make_min_heap) | A queue for numbers or texts in which the smallest comes first. |
| [`make_max_heap`](#make_max_heap) | A queue for numbers or texts in which the greatest comes first. |
| [`heap_sort`](#heap_sort) | The items of a list in order, as a new list. |
| [`nlargest`](#nlargest) | The `k` greatest of a list, the greatest first: numbers, texts, or lists of those, of which the second counts when the first are equal. |
| [`nsmallest`](#nsmallest) | The `k` smallest of a list, the smallest first, or those for which `key_fn` gives the least. |

## make_heap

```omg
heap.make_heap(cmp_fn: Proc | Dict): Dict
```

An empty queue. `cmp_fn(a, b)` says whether `a` comes before `b`: with true or false, or
with a number, which is less than 0 if it does. It gives a dict with these procs:

- `push(v)`: put something in
- `pop()`: take out the first; a ValueError if nothing is in it
- `peek()`: the first, which stays in it; a ValueError if nothing is
- `size()`, `is_empty()`, `clear()`
- `to_sorted_list()`: all of it in order; the queue stays as it is

Of things that are equally urgent any can come first.

```omg
heap.make_heap(proc(a, b) { return a < b }).pop()      # ValueError
```

## make_min_heap

```omg
heap.make_min_heap(): Dict
```

A queue for numbers or texts in which the smallest comes first.

```omg
alloc h := heap.make_min_heap()
for n in [3, 1, 2] { h.push(n) }
h.pop()                                    # 1
h.to_sorted_list()                         # [2, 3]
```

## make_max_heap

```omg
heap.make_max_heap(): Dict
```

A queue for numbers or texts in which the greatest comes first.

```omg
alloc h := heap.make_max_heap()
for n in [3, 1, 2] { h.push(n) }
h.peek()                                   # 3
```

## heap_sort

```omg
heap.heap_sort(xs: List): List
```

The items of a list in order, as a new list. `list.sort` is the usual way: it is as fast
and can do more.

```omg
heap.heap_sort([3, 1, 2])                  # [1, 2, 3]
```

## nlargest

```omg
heap.nlargest(xs: List, k: Int, key_fn: Proc | Dict | None := none): List
```

The `k` greatest of a list, the greatest first: numbers, texts, or lists of those, of
which the second counts when the first are equal. With `key_fn` those for which it gives
the greatest. For a few of very many this is much faster than to sort them all with
`list.sort` or `list.sort_on`, and gives the same.

```omg
heap.nlargest([5, 1, 9, 7], 2)             # [9, 7]
heap.nlargest(["fig", "banana", "pear"], 2, length)      # ["banana", "pear"]
heap.nlargest([[2, "Bo"], [7, "Ada"], [5, "Cy"]], 1)     # [[7, "Ada"]]
```

## nsmallest

```omg
heap.nsmallest(xs: List, k: Int, key_fn: Proc | Dict | None := none): List
```

The `k` smallest of a list, the smallest first, or those for which `key_fn` gives the
least.

```omg
heap.nsmallest([5, 1, 9, 7], 2)            # [1, 5]
heap.nsmallest(["fig", "banana", "pear"], 2, length)     # ["fig", "pear"]
```
