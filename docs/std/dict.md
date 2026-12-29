<!-- Made from std/dict.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/dict

Rebuilding dicts, and asking them for what may not be there.

```omg
import "std/dict" as dict
```

None of these changes the dict it is given. The keys of a dict are texts, and they
stay in the order in which they were added. What is built into the language is not
here: `d.key`, `d["key"]`, `has_key(d, "key")`, `dict_delete(d, "key")`,
`for key, value in d`, and `{key: value * 2 for key, value in d}`.

| | |
| --- | --- |
| [`keys`](#keys) | The keys, as `dict_keys(d)`. |
| [`values`](#values) | The values. |
| [`items`](#items) | Pairs of a key and its value. |
| [`get`](#get) | The value of a key, or `default_val` if there is no such key. |
| [`copy`](#copy) | A dict of its own with the same keys and values. |
| [`merge`](#merge) | What is in `a` and in `b`. |
| [`options`](#options) | The settings of a call: those that are usual, with the given ones in their place. |
| [`is_empty`](#is_empty) | Is nothing in it? |
| [`from_items`](#from_items) | A dict out of pairs of a key and a value. |
| [`filter`](#filter) | Only the entries that `fn(key, value)` says true to. |
| [`map_values`](#map_values) | The same keys, with what `fn` makes of each value. |
| [`invert`](#invert) | The values as keys and the keys as values. |
| [`pick`](#pick) | Only the entries with these keys. |
| [`omit`](#omit) | All entries but those with these keys. |
| [`sort`](#sort) | The same entries in the order of their keys, or, with a second argument, in the order of what `key_fn(key, value)` gives. |

## keys

```omg
dict.keys(d: Dict): [String]
```

The keys, as `dict_keys(d)`.

```omg
dict.keys({a: 1, b: 2})                    # ["a", "b"]
```

## values

```omg
dict.values(d: Dict): List
```

The values.

```omg
dict.values({a: 1, b: 2})                  # [1, 2]
```

## items

```omg
dict.items(d: Dict): [List]
```

Pairs of a key and its value.

```omg
dict.items({a: 1, b: 2})                   # [["a", 1], ["b", 2]]
```

## get

```omg
dict.get(d: Dict, key, default_val := none)
```

The value of a key, or `default_val` if there is no such key. (`d[key]` raises a
KeyError then.)

```omg
dict.get({port: 8080}, "port", 80)         # 8080
dict.get({}, "port", 80)                   # 80
dict.get({}, "port")                       # none
```

## copy

```omg
dict.copy(d: Dict): Dict
```

A dict of its own with the same keys and values. `{**d}` is the same.

```omg
dict.copy({a: 1})                          # {a: 1}
```

## merge

```omg
dict.merge(a: Dict, b: Dict): Dict
```

What is in `a` and in `b`. Where both have a key, the value is that of `b`.
`{**a, **b}` is the same.

```omg
dict.merge({size: 1, color: "red"}, {size: 5})     # {size: 5, color: "red"}
```

## options

```omg
dict.options(given: Dict, usual: Dict, who: String): Dict
```

The settings of a call: those that are usual, with the given ones in their place. A name that
is not among the usual ones is a ValueError, because a misspelt setting would do
nothing and say nothing. `who` begins the text of that error.

```omg
proc draw(options := {}) {
    alloc o := dict.options(options, {width: 80, color: "red"}, "draw")
    return f"{o.width} {o.color}"
}
draw({width: 20})                          # "20 red"
draw({colour: "blue"})                     # ValueError
```

## is_empty

```omg
dict.is_empty(d: Dict): Bool
```

Is nothing in it?

```omg
dict.is_empty({})                          # true
```

## from_items

```omg
dict.from_items(pairs: List): Dict
```

A dict out of pairs of a key and a value.

```omg
dict.from_items([["a", 1], ["b", 2]])      # {a: 1, b: 2}
```

## filter

```omg
dict.filter(d: Dict, fn: Proc | Dict): Dict
```

Only the entries that `fn(key, value)` says true to.

```omg
dict.filter({ada: 36, bo: 9}, proc(name, age) { return age >= 18 })    # {ada: 36}
```

## map_values

```omg
dict.map_values(d: Dict, fn: Proc | Dict): Dict
```

The same keys, with what `fn` makes of each value.

```omg
dict.map_values({a: 1, b: 2}, proc(v) { return v * 10 })   # {a: 10, b: 20}
```

## invert

```omg
dict.invert(d: Dict): {String}
```

The values as keys and the keys as values. Of keys with the same value the last one
is kept.

```omg
dict.invert({de: "Germany", fr: "France"})         # {Germany: "de", France: "fr"}
```

## pick

```omg
dict.pick(d: Dict, keys_list: List): Dict
```

Only the entries with these keys. Keys that are not there are left out.

```omg
dict.pick({name: "Ada", age: 36, id: 7}, ["name", "id"])   # {name: "Ada", id: 7}
```

## omit

```omg
dict.omit(d: Dict, keys_list: List): Dict
```

All entries but those with these keys.

```omg
dict.omit({name: "Ada", age: 36, id: 7}, ["id"])   # {name: "Ada", age: 36}
```

## sort

```omg
dict.sort(d: Dict, key_fn: Proc | Dict | None := none, down: Bool := false): Dict
```

The same entries in the order of their keys, or, with a second argument, in the order
of what `key_fn(key, value)` gives. With `down` the greatest comes first.

```omg
dict_keys(dict.sort({b: 1, c: 3, a: 2}))                       # ["a", "b", "c"]
alloc counts := {the: 9, a: 12, omg: 1}
dict_keys(dict.sort(counts, proc(word, n) { return n }, true)) # ["a", "the", "omg"]
```
