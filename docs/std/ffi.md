<!-- Made from std/ffi.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/ffi

Calling libraries that are written in C, and the memory they work with.

```omg
import "std/ffi" as ffi

alloc c := ffi.libc()
alloc length_of := c.bind("strlen", "u64:str")
length_of("hello")                         # 5
```

A kind of value in C is a text here: `i8`, `i16`, `i32` and `i64` are whole numbers of so
many bits, `u8` to `u64` those without a sign, `f32` and `f64` numbers with a fraction,
`ptr` is an address, `str` a text that ends with a zero byte, and `void` nothing. What a C
function gives and takes is written as `"f64:f64,i32"`: first what it gives. `int` is
`i32`, `size_t` is `u64`, `double` is `f64`, and `char *` is `str` or `ptr`.

C checks nothing. A wrong signature or a wrong address ends the program or spoils its
memory, and no `except` helps against it. It works in programs of machine code, on
the interpreter and through C on 64-bit systems, and not in JavaScript.

| | |
| --- | --- |
| [`sizeof`](#sizeof) | How many bytes a value of a kind takes. |
| [`alignof`](#alignof) | Of how many bytes the address of such a value has to be a multiple. |
| [`sig_arity`](#sig_arity) | How many values a function takes that has this signature. |
| [`Library`](#library) | A library that is loaded: what `ffi.open` and `ffi.libc` give. |
| [`Library.sym`](#librarysym) | The address of a function or a variable of the library. |
| [`Library.call`](#librarycall) | Call a function once. |
| [`Library.bind`](#librarybind) | A proc that calls a function of the library, with up to six values. |
| [`Library.close`](#libraryclose) | Let the library go. |
| [`Buffer`](#buffer) | Memory that C can read and write, at the address `ptr`, of `size` bytes: what `ffi.buffer` and the procs that begin with `from_` give. |
| [`Buffer.read`](#bufferread) | The value of a kind that stands `offset` bytes behind the beginning. |
| [`Buffer.write`](#bufferwrite) | Put a value of a kind there. |
| [`Buffer.bytes`](#bufferbytes) | All of it, as bytes of OMG. |
| [`Buffer.cstr`](#buffercstr) | The text at its beginning, up to the first zero byte. |
| [`Buffer.wstr`](#bufferwstr) | The text at its beginning when it is one of Windows, with two bytes for a character. |
| [`Buffer.free`](#bufferfree) | Give the memory back. |
| [`StructInstance`](#structinstance) | A `struct` in memory, at the address `ptr`: what calling a `Struct` gives, and its `wrap`. |
| [`StructInstance.get`](#structinstanceget) | What is in a field: a list where the field is an array, and bytes for one of `u8`. |
| [`StructInstance.set`](#structinstanceset) | Put a value into a field. |
| [`StructInstance.to_dict`](#structinstanceto_dict) | All fields as a dict. |
| [`StructInstance.free`](#structinstancefree) | Give the memory back, if it was made for this and not given by C. |
| [`Struct`](#struct) | How a `struct` of C lies in memory, with the gaps that a C compiler leaves: what `ffi.struct_def` gives. |
| [`Struct.offset_of`](#structoffset_of) | How many bytes a field is behind the beginning. |
| [`Struct.allocate`](#structallocate) | One in new memory, filled with zeros. |
| [`Struct.new`](#structnew) | The same as `allocate`. |
| [`Struct.wrap`](#structwrap) | One that is in memory already, at an address that C gave. |
| [`Callback`](#callback) | A proc that C can call, at the address `ptr`: what `ffi.callback` gives. |
| [`Callback.free`](#callbackfree) | C may not call it any more. |
| [`open`](#open) | Load a library: a name that the system finds, or a path. |
| [`buffer`](#buffer-1) | Memory of so many bytes, all zero. |
| [`from_bytes`](#from_bytes) | Memory with these bytes in it. |
| [`from_cstr`](#from_cstr) | Memory with a text in it as C has them, with a zero byte at its end. |
| [`from_wstr`](#from_wstr) | Memory with a text in it as functions of Windows want them whose names end with `W`. |
| [`struct_def`](#struct_def) | A `struct`, from a list of its fields in their order: `[name, kind]`, or `[name, kind, count]` for an array. |
| [`callback`](#callback-1) | A proc for a function that wants the address of one. |
| [`is_windows`](#is_windows) | Is this Windows? |
| [`libc`](#libc) | The C library of the system: `msvcrt.dll` on Windows, and what every program is linked with elsewhere. |

## sizeof

```omg
ffi.sizeof(kind: String): Int
```

How many bytes a value of a kind takes.

```omg
ffi.sizeof("i32")                          # 4
ffi.sizeof("int")                          # ValueError
```

## alignof

```omg
ffi.alignof(kind: String): Int
```

Of how many bytes the address of such a value has to be a multiple.

```omg
ffi.alignof("f64")                         # 8
```

## sig_arity

```omg
ffi.sig_arity(sig: String): Int
```

How many values a function takes that has this signature.

```omg
ffi.sig_arity("i32:ptr,u64")               # 2
```

## Library

```omg
ffi.Library(path)
```

A library that is loaded: what `ffi.open` and `ffi.libc` give.

Load the shared library at `path` via `ffi_open`.

## Library.sym

```omg
sym(name)
```

The address of a function or a variable of the library. SystemError.NotFound if it has none
of that name.

## Library.call

```omg
call(name, sig, args)
```

Call a function once.

```omg
ffi.libc().call("abs", "i32:i32", [-3])    # 3
```

## Library.bind

```omg
bind(name, sig)
```

A proc that calls a function of the library, with up to six values.

```omg
alloc power := ffi.libc().bind("labs", "i64:i64")
power(-9)                                  # 9
```

## Library.close

```omg
close()
```

Let the library go. Procs that `bind` gave must not be called any more.

## Buffer

```omg
ffi.Buffer(size)
```

Memory that C can read and write, at the address `ptr`, of `size` bytes: what `ffi.buffer`
and the procs that begin with `from_` give. It stays until `free()` is called.

Allocate `size` zero-initialized native bytes.

## Buffer.read

```omg
read(kind, offset)
```

The value of a kind that stands `offset` bytes behind the beginning. With `"cstr"` it is a
text up to the next zero byte, and with a number in place of the kind so many bytes.

## Buffer.write

```omg
write(kind, offset, val)
```

Put a value of a kind there.

```omg
alloc b := ffi.buffer(8)
b.write("i32", 4, -1)
b.read("i32", 4)                           # -1
b.read("u8", 0)                            # 0
b.free()
```

## Buffer.bytes

```omg
bytes()
```

All of it, as bytes of OMG.

## Buffer.cstr

```omg
cstr()
```

The text at its beginning, up to the first zero byte.

## Buffer.wstr

```omg
wstr()
```

The text at its beginning when it is one of Windows, with two bytes for a character.

```omg
ffi.from_wstr("Grüße").wstr()              # "Grüße"
```

## Buffer.free

```omg
free()
```

Give the memory back. Nothing may use it any more; a second time does nothing.

## StructInstance

```omg
ffi.StructInstance(layout, ptr, owned)
```

A `struct` in memory, at the address `ptr`: what calling a `Struct` gives, and its `wrap`.

Bind `layout` to native address `ptr`. When `owned` is true, `free()` releases `ptr`.

## StructInstance.get

```omg
get(field)
```

What is in a field: a list where the field is an array, and bytes for one of `u8`.

## StructInstance.set

```omg
set(field, val)
```

Put a value into a field. An array takes a list or bytes, which may be shorter.

## StructInstance.to_dict

```omg
to_dict()
```

All fields as a dict.

## StructInstance.free

```omg
free()
```

Give the memory back, if it was made for this and not given by C.

## Struct

```omg
ffi.Struct(fields)
```

How a `struct` of C lies in memory, with the gaps that a C compiler leaves: what
`ffi.struct_def` gives. `size` is how many bytes it takes. Called like a proc it makes one,
filled with zeros.

## Struct.offset_of

```omg
offset_of(name)
```

How many bytes a field is behind the beginning.

## Struct.allocate

```omg
allocate()
```

One in new memory, filled with zeros.

## Struct.new

```omg
new()
```

The same as `allocate`.

## Struct.wrap

```omg
wrap(ptr)
```

One that is in memory already, at an address that C gave.

## Callback

```omg
ffi.Callback(sig, fn)
```

A proc that C can call, at the address `ptr`: what `ffi.callback` gives.

Validate `sig` and register `fn` in a native callback trampoline slot.

## Callback.free

```omg
free()
```

C may not call it any more. There are only so many at a time, so give back what you do not
need.

## open

```omg
ffi.open(path: String): Library
```

Load a library: a name that the system finds, or a path. SystemError.NotFound if there is none.

```omg
alloc z := ffi.open("libz.so.1")
```

## buffer

```omg
ffi.buffer(size: Int): Buffer
```

Memory of so many bytes, all zero.

## from_bytes

```omg
ffi.from_bytes(b: List): Buffer
```

Memory with these bytes in it.

```omg
ffi.from_bytes([1, 2, 255]).read("u8", 2)  # 255
```

## from_cstr

```omg
ffi.from_cstr(s: String): Buffer
```

Memory with a text in it as C has them, with a zero byte at its end. For a function that
only reads the text while it is called, `str` in its signature is enough.

```omg
alloc b := ffi.from_cstr("hello")
b.size                                     # 6
ffi.libc().call("toupper", "i32:i32", [b.read("u8", 0)])       # 72
```

## from_wstr

```omg
ffi.from_wstr(s: String): Buffer
```

Memory with a text in it as functions of Windows want them whose names end with `W`.

## struct_def

```omg
ffi.struct_def(fields: List): Struct
```

A `struct`, from a list of its fields in their order: `[name, kind]`, or
`[name, kind, count]` for an array.

```omg
alloc Point := ffi.struct_def([["x", "i32"], ["y", "f64"], ["tag", "u8", 4]])
Point.size                                 # 24
alloc p := Point()
p.set("x", 3)
p.set("y", 0.5)
p.get("x")                                 # 3
p.to_dict().y                              # 0.5
p.free()
```

## callback

```omg
ffi.callback(sig: String, fn: Proc | Dict): Callback
```

A proc for a function that wants the address of one.

```omg
proc compare(a, b) { return ffi_read(a, "i32", 0) - ffi_read(b, "i32", 0) }
alloc numbers := ffi.buffer(12)
for i, n in [30, 10, 20] { numbers.write("i32", i * 4, n) }
alloc by := ffi.callback("i32:ptr,ptr", compare)
ffi.libc().call("qsort", "void:ptr,u64,u64,ptr", [numbers.ptr, 3, 4, by.ptr])
[numbers.read("i32", i * 4) for i in 0..3]         # [10, 20, 30]
by.free()
```

## is_windows

```omg
ffi.is_windows(): Bool
```

Is this Windows?

## libc

```omg
ffi.libc(): Library
```

The C library of the system: `msvcrt.dll` on Windows, and what every program is linked with
elsewhere.
