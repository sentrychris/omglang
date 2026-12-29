# 12. Built-in functions

This page has the rules for all of them, and for those that calculate and that change values exactly what they do. What the others do, those for files, programs, the network and so on, stands in [the list of all of them](../built-in-functions.md) and in
[the reference](../agents/language.md#builtins).

## All of them

**[builtins.names]** The name of a built-in function can be used without an import. What a program declares under this name [goes first](03-names.md) where it can be seen. So a program stays as it is when a later version brings a function with a name that it uses.

```omg
;;;omg
proc length(x) { return "mine" }
emit length([1])                # mine
```

**[builtins.values]** Without a call the name is a Proc like others. `panic`, `raise`, `exit` and `exit_with_error` can be used so too, but `raise` without a text means the error that was caught only when it is called by its name.

```omg
;;;omg
alloc measure := length
emit [measure("abc"), [n |> hex for n in [10, 255]], measure == length]         # [3, ["a", "ff"], true]
```

**[builtins.arguments]** What is given is tested before anything happens: a wrong number of arguments is a TypeError, and in a call by the name of the function a [SyntaxError](06-procs.md) before the program runs. A value of a kind that the function does not take is a TypeError, and one of the right kind with which it can do nothing a ValueError.

```omg
;;;omg
floor("4")                      # TypeError
```

```omg
;;;omg
sqrt(-4)                        # ValueError
```

```omg
;;;omg
alloc root := sqrt
emit root(4, 2)                 # TypeError
```

```omg
;;;omg
emit 1
emit sqrt(4, 2)                 # SyntaxError
```

**[builtins.nothing]** A function that has nothing to give gives `none`.

```omg
;;;omg
emit [append([], 1) == none, print("") == none]         # [true, true]
```

**[builtins.call]** `call_builtin(name, values)` calls the one with this name with up to 5 values from a List. A name that none has is a TypeError.

```omg
;;;omg
emit call_builtin("length", ["abc"])    # 3
call_builtin("nothing", [])     # TypeError
```

**[builtins.type-of]** `type_of(x)` is a number for the [kind](02-values.md) of a value: 0 `none`, 1 Bool, 2 Int, 3 Float, 4 String, 5 List, 6 Dict, 7 Proc.

```omg
;;;omg
emit [type_of(x) for x in [none, true, 1, 1.0, "", [], {}, type_of]]    # [0, 1, 2, 3, 4, 5, 6, 7]
```

## Numbers

**[builtins.same]** `same(a, b)` is whether two values are one and the same List, Dict, object or Proc, so that a change of the one is a change of the other. For all other values it is `a == b`.

```omg
;;;omg
alloc a := [1]
alloc b := a
emit [same(a, b), same(a, [1]), a == [1]]       # [true, false, true]
```

**[builtins.int]** `int(x)` is an Int as it is, a Float without what stands behind its point, 1 or 0 for a Bool, and for a String the number that it writes: decimal digits, a sign in front or none, and nothing else. A number that does not fit, `nan` and any other String are a ValueError, and other values a TypeError, `none` too.

```omg
;;;omg
emit [int(3.9), int(-3.9), int("-12"), int("+7"), int(true), int(none ?? 0)]    # [3, -3, -12, 7, 1, 0]
int("1_000")                    # ValueError
```

**[builtins.float]** `float(x)` is the Float for a number or a Bool, and for a String the Float that is nearest to what it writes: digits with an optional sign, point and exponent, or `inf`, `infinity` or `nan` in letters of any size. Any other String is a ValueError, and other values a TypeError.

```omg
;;;omg
emit [float(1), float("1e3"), float("-.5"), float("INF")]       # [1.0, 1000.0, -0.5, inf]
float(" 1")                     # ValueError
```

**[builtins.round]** `floor(x)`, `ceil(x)` and `round(x)` are the next Int below, the next above and the nearest, of two that are as near the even one. One that does not fit is a ValueError.

```omg
;;;omg
emit [floor(-1.5), ceil(-1.5), round(2.5), round(3.5), round(7)]        # [-2, -1, 2, 4, 7]
floor(1e30)                     # ValueError
```

**[builtins.abs]** `abs(x)` is a number without its sign, an Int for an Int. For the least Int it is a ValueError.

```omg
;;;omg
emit [abs(-3), abs(-3.5)]       # [3, 3.5]
abs(-9223372036854775807 - 1)   # ValueError
```

**[builtins.functions]** `sqrt(x)` is the Float nearest to the square root, a ValueError for less than 0. `log(x)`, the natural logarithm, is a ValueError for 0 and less. `sin`, `cos` and `tan` take an angle in radians. The last digit of these four, and of `pow` and `**` for Floats, is left open. These functions, `sqrt` and `pow` take a String that `float()` takes as its number. *That may change before 1.0.*

```omg
;;;omg
emit [sqrt(2), round(log(100.0) * 1000), round(sin(1) * 1000), round(cos(1) * 1000), round(tan(1) * 1000)]      # [1.4142135623730951, 4605, 841, 540, 1557]
log(0)                          # ValueError
```

**[builtins.pow]** `pow(a, b)` is [`a ** b`](04-expressions.md).

```omg
;;;omg
emit [pow(2, 10), pow(2, -1)]   # [1024, 0.5]
```

**[builtins.digits]** `hex(n)` and `binary(n)` are the digits of an Int in base 16, with small letters, and 2, with `-` in front if it is less than 0. `binary(n, w)` is the last `w` digits of its two's complement, with zeros in front.

```omg
;;;omg
emit [hex(255), hex(-255), binary(5), binary(5, 8), binary(-1, 4)]      # ["ff", "-ff", "101", "00000101", "1111"]
binary(5, 0)                    # ValueError
```

**[builtins.bits]** `float_bits(s)` is the 64 bits of the Float that the String `s` writes, as an Int, and `bits_to_float(n)` the Float with these bits.

```omg
;;;omg
emit [float_bits("1.0"), bits_to_float(4611686018427387904)]    # [4607182418800017408, 2.0]
```

## Texts

**[builtins.length]** `length(x)` is the number of characters of a String, of items of a List, and of keys of a Dict, which for an object includes `__class__`, unless its class has a [`__len__`](07-classes.md#operators). For other values it is a TypeError.

```omg
;;;omg
emit [length("Zoë"), length([1, 2]), length({a: 1})]    # [3, 2, 1]
length(5)                       # TypeError
```

**[builtins.find]** `str_find(s, t)` is the first place where the String `t` begins in `s`, or -1. `str_find(s, t, from)` looks from the place `from` on, which counts from the end if it is less than 0. An empty `t` is found at once, unless `from` lies behind the end.

```omg
;;;omg
emit [str_find("banana", "na"), str_find("banana", "na", 3), str_find("banana", "x"), str_find("banana", "a", -1), str_find("banana", "")]      # [2, 4, -1, 5, 0]
str_find("a5", 5)               # TypeError
```

**[builtins.chr]** `chr(n)` is the String of the one character with the number `n` in Unicode, and `ascii(c)` the number of the character that `c` consists of. A number that is none of a character, also 0xD800 to 0xDFFF, is a ValueError; a String that is not one character is a TypeError.

```omg
;;;omg
emit [chr(0x20AC), ascii("€")]  # ["€", 8364]
chr(0xD800)                     # ValueError
```

**[builtins.string-bytes]** `string_bytes(s)` is the bytes of a String in UTF-8 as a byte list. `bytes_to_string(b)` is the String with these bytes, from a byte list or a List of Ints from 0 to 255. It does not look whether they are UTF-8; what is not, is [left open](13-differences.md).

```omg
;;;omg
emit [string_bytes("é"), bytes_to_string([72, 105])]    # [[195, 169], "Hi"]
```

**[builtins.join]** `list_join(xs, s)` is the Strings of a List with the String `s` between them. An item that is no String is a TypeError.

```omg
;;;omg
emit list_join(["a", "b", "c"], ", ")   # a, b, c
list_join(["a", 1], "")         # TypeError
```

## Lists, dicts and bytes

**[builtins.append]** `append(xs, x)` puts `x` behind the last item of the List itself. `list_pop(xs)` takes the last item out and gives it, `list_pop(xs, i)` the one at `i`, which counts from the end if it is less than 0; what is not there is an IndexError.

```omg
;;;omg
alloc xs := [1, 2, 3]
append(xs, 4)
emit [list_pop(xs), list_pop(xs, 0), xs]        # [4, 1, [2, 3]]
list_pop([])                    # IndexError
```

**[builtins.truncate]** `list_truncate(xs, n)` keeps the first `n` items of the List itself, or all if there are fewer. A negative `n` is a ValueError.

```omg
;;;omg
alloc xs := [1, 2, 3]
list_truncate(xs, 1)
list_truncate(xs, 5)
emit xs                         # [1]
```

**[builtins.repeat]** `list_repeat(x, n)` is a new List with `n` times the same `x`, and `bytes_repeat(x, n)` a new byte list with an Int from 0 to 255. A negative `n` is a ValueError.

```omg
;;;omg
alloc rows := list_repeat([], 2)
append(rows[0], 1)
emit [rows, bytes_repeat(7, 3)]         # [[[1], [1]], [7, 7, 7]]
```

**[builtins.to-bytes]** `to_bytes(x)` is a new byte list from a List of Ints, a String (its UTF-8) or a byte list. An Int outside of 0 to 255 is a ValueError, and an item that is no Int a TypeError; the same holds for all that is stored in a byte list.

```omg
;;;omg
alloc b := to_bytes("é")
b[0] := 255
emit [b, to_bytes([])]          # [[255, 169], []]
b[0] := 256                     # ValueError
```

**[builtins.bytes-copy]** `bytes_copy(a, i, b, j, n)` copies `n` bytes of the byte list `a` from the place `i` to the place `j` of `b`, as if all were read before the first is written. What is not inside of both is an IndexError, and nothing is copied.

```omg
;;;omg
alloc b := to_bytes([1, 2, 3, 4])
bytes_copy(b, 0, b, 1, 3)
emit b                          # [1, 1, 2, 3]
bytes_copy(b, 0, b, 2, 3)       # IndexError
```

**[builtins.keys]** `dict_keys(d)` is a new List with the keys in their [order](02-values.md). `has_key(d, k)` is the same as `k in d` for a Dict, and `false` when `d` is none.

```omg
;;;omg
emit [dict_keys({b: 1, a: 2}), has_key({a: none}, "a"), has_key(5, "a")]        # [["b", "a"], true, false]
```

**[builtins.delete]** `dict_delete(d, k)` takes a key out of the Dict itself and says whether it was there. The others keep their order.

```omg
;;;omg
alloc d := {a: 1, b: 2, c: 3}
emit [dict_delete(d, "b"), dict_delete(d, "b"), d]      # [true, false, {a: 1, c: 3}]
```

**[builtins.freeze]** `freeze(d)` is a copy of a Dict into which nothing can be stored: a FrozenWriteError. Its values are the same ones, and what is in them can be changed.

```omg
;;;omg
alloc d := freeze({xs: []})
append(d.xs, 1)
emit d                          # {xs: [1]}
d.xs := []                      # FrozenWriteError
```

**[builtins.value-bytes]** `value_to_bytes(x)` writes a value as bytes and `bytes_to_value(b)` makes an equal one of them. They are the same in every way to run a program, and later versions read those of earlier ones. For objects both get a List with their classes, in the same order. A Proc, and an object of another class, is a
TypeError; bytes that nothing wrote so are a ValueError.

```omg
;;;omg
class P { proc init(x) { self.x := x } }
alloc b := value_to_bytes([1.5, P("a"), {k: none}], [P])
emit bytes_to_value(b, [P])[1].x        # a
bytes_to_value(to_bytes([1, 2]))        # ValueError
```

## The program

**[builtins.exit]** `exit(n)` ends the program with the exit code `n`, and `exit_with_error(text)` writes the text to the error output and ends it with 1. What was shown before is written. Nothing of the program runs after it.

```omg
;;;omg
defer emit "not shown"
emit "the end"                  # the end
exit(0)
```

**[builtins.output]** `print(s)` writes a String to the output without a line end. What `emit` and `print` wrote comes out in this order, and at the latest when the program waits for input, starts another one or ends.

```omg
;;;omg
print("a")
print("b\n")
emit "c"
```

```output
ab
c
```

**[builtins.input]** `stdin_readline()` is the next line of the input without its line end, or `false` when there is no more. `stdin_read()` is all that is left as a String, `stdin_read_bytes()` as a byte list.

```omg
;;;omg
emit stdin_readline() == false          # true
```

**[builtins.system]** What the functions for files, programs, the network, terminals, windows, sound and libraries raise is a [kind of the system](09-errors.md#errors-of-the-system). Where a system or a way to run a program does not have one it raises `Unsupported` of its group and does nothing.

```omg
;;;omg
read_file("there is no such file")      # FileError.NotFound
```

**[builtins.authorities]** `system_authorities()` gives the certificates that the system trusts as authorities for servers of TLS and those that it refuses: a Dict with the Lists `trusted` and `refused`, each certificate as a byte list (DER). What is refused goes before what is trusted. The order in them means nothing, and the same certificate can be there twice. Where a system does not say it, as Linux and JavaScript, it is `SystemError.Unsupported`, not two empty Lists. Nobody is asked anything, and nothing is fetched from the network.

```omg
;;;omg
try {
    emit [type_of(l) == type_of([]) for l in list_of(system_authorities())] == [true, true]     # true
} except _: SystemError.Unsupported {
    emit true
}
proc list_of(all) { return [all.trusted, all.refused] }
```
