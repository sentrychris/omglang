// Reference data for OMG's built-in functions and injected globals.
//
// Keep in step with `cc_builtins` in src/compiler.omg and with
// `rt_bi_init` in src/runtime/x64/builtins.omg (which also gives the
// argument counts). test/builtins.test.ts fails when a builtin the
// compiler knows is missing here, or the other way round, and runs every
// example below through bin/omg.

export type ValueType =
    | 'int' | 'float' | 'number' | 'string' | 'bool' | 'list' | 'dict'
    | 'frozen dict' | 'proc' | 'none' | 'any' | 'never';

export interface ParamDoc {
    name: string;
    doc: string;
}

export interface BuiltinDoc {
    name: string;
    category: string;
    /** One entry per accepted argument count, shortest first. */
    signatures: string[];
    /** Parameters of the longest signature. */
    params: ParamDoc[];
    minArgs: number;
    maxArgs: number;
    /** One sentence, shown in completion lists. */
    summary: string;
    /** More, in Markdown. */
    details?: string;
    returns?: string;
    returnType?: ValueType;
    /** "Kind: when". */
    raises?: string[];
    /** OMG source. A trailing `# → text` is the line that statement prints. */
    example?: string;
    /** False for examples that wait, need a terminal, or depend on the machine. */
    runnable?: boolean;
    /** Where it behaves differently. */
    platform?: string;
    see?: string[];
}

function b(doc: BuiltinDoc): BuiltinDoc {
    return doc;
}

const NOT_PROMISED = 'For the standard library only: it may change with any version.';

export const BUILTINS: readonly BuiltinDoc[] = [
    // --- Strings and characters ------------------------------------------
    b({
        name: 'length',
        category: 'Strings and collections',
        signatures: ['length(x)'],
        params: [{ name: 'x', doc: 'A string, a list, a byte list or a dict.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Number of characters in a string, items in a list or byte list, or entries in a dict.',
        details: 'Strings are counted in characters (Unicode code points), not bytes. Use `length(string_bytes(s))` for the byte count.',
        returns: 'An int.',
        returnType: 'int',
        raises: ['TypeError: `x` is not a string, list or dict.'],
        example: 'emit length("héllo")          # → 5\nemit length([10, 20, 30])     # → 3\nemit length({a: 1, b: 2})     # → 2'
    }),
    b({
        name: 'chr',
        category: 'Strings and collections',
        signatures: ['chr(n)'],
        params: [{ name: 'n', doc: 'An int Unicode scalar value (0 to 1114111, excluding surrogates 55296..57343).' }],
        minArgs: 1, maxArgs: 1,
        summary: 'One-character string for the Unicode code point `n`.',
        details: 'Accepts any Unicode scalar value from 0 to 1114111 (0x10FFFF), excluding UTF-16 surrogates (55296..57343). Inverse of `ascii`.',
        returns: 'A one-character string.',
        returnType: 'string',
        raises: ['TypeError: `n` is not an int.', 'ValueError: `n` is outside the valid Unicode scalar value range.'],
        example: 'emit chr(65)                  # → A\nemit chr(72) + chr(105)       # → Hi',
        see: ['ascii', 'bytes_to_string']
    }),
    b({
        name: 'ascii',
        category: 'Strings and collections',
        signatures: ['ascii(c)'],
        params: [{ name: 'c', doc: 'A string of exactly one character.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Code point of a one-character string.',
        returns: 'An int.',
        returnType: 'int',
        raises: ['TypeError: `c` is not a string of exactly one character.'],
        example: 'emit ascii("A")               # → 65\nemit ascii("é")               # → 233',
        see: ['chr', 'string_bytes']
    }),
    b({
        name: 'string_bytes',
        category: 'Strings and collections',
        signatures: ['string_bytes(s)'],
        params: [{ name: 's', doc: 'A string.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'The UTF-8 bytes of a string, as a byte list.',
        details: 'Indexing a string walks it from the start, so scanning a long text is much faster over its bytes. The result is a byte list: it reads like a list of ints, and holds nothing but whole numbers from 0 to 255. `to_bytes(s)` gives the same.',
        returns: 'A byte list.',
        returnType: 'list',
        example: 'emit string_bytes("hé")       # → [104, 195, 169]',
        see: ['bytes_to_string', 'to_bytes']
    }),
    b({
        name: 'bytes_to_string',
        category: 'Strings and collections',
        signatures: ['bytes_to_string(bytes)'],
        params: [{ name: 'bytes', doc: 'A byte list, or a list of ints, each 0 to 255.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Builds a string from UTF-8 bytes.',
        details: 'The inverse of `string_bytes`.',
        returns: 'A string.',
        returnType: 'string',
        example: 'emit bytes_to_string([104, 105])    # → hi',
        see: ['string_bytes', 'chr']
    }),
    b({
        name: 'str_find',
        category: 'Strings and collections',
        signatures: ['str_find(s, sub)', 'str_find(s, sub, start)'],
        params: [
            { name: 's', doc: 'The string to search in.' },
            { name: 'sub', doc: 'The substring to look for.' },
            { name: 'start', doc: 'Character index to start searching from. Negative values count from the end.' }
        ],
        minArgs: 2, maxArgs: 3,
        summary: 'First character index where `sub` appears in `s`, or `-1` if not found.',
        details: 'Indexes are counted in Unicode characters (code points), matching `length` and indexing. An empty `sub` matches at `start` (clamped to `0` when negative) as long as `start <= length(s)`.',
        returns: 'An int character index, or `-1`.',
        returnType: 'int',
        raises: ['TypeError: `s` or `sub` is not a string, or `start` is not an int.'],
        example: 'emit str_find("banana", "an")      # → 1\nemit str_find("banana", "an", 2)   # → 3\nemit str_find("banana", "xy")      # → -1',
        see: ['length', 'list_join']
    }),
    b({
        name: 'hex',
        category: 'Strings and collections',
        signatures: ['hex(n)'],
        params: [{ name: 'n', doc: 'An int.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Lowercase hexadecimal text of an int, without a `0x` prefix.',
        details: 'A negative number gets a leading minus sign.',
        returns: 'A string.',
        returnType: 'string',
        raises: ['TypeError: `n` is not an int.'],
        example: 'emit hex(255)                 # → ff\nemit hex(-255)                # → -ff',
        see: ['binary']
    }),
    b({
        name: 'binary',
        category: 'Strings and collections',
        signatures: ['binary(n)', 'binary(n, width)'],
        params: [
            { name: 'n', doc: 'An int.' },
            { name: 'width', doc: 'How many bits to show. Gives the low `width` bits of `n` in two\'s complement, padded with zeros.' }
        ],
        minArgs: 1, maxArgs: 2,
        summary: 'Binary text of an int, optionally as a fixed number of bits.',
        returns: 'A string.',
        returnType: 'string',
        example: 'emit binary(5)                # → 101\nemit binary(5, 8)             # → 00000101\nemit binary(-1, 8)            # → 11111111',
        see: ['hex']
    }),

    // --- Numbers ----------------------------------------------------------
    b({
        name: 'int',
        category: 'Numbers',
        signatures: ['int(x)'],
        params: [{ name: 'x', doc: 'A float, a string of decimal digits (with an optional sign), a bool or an int.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Converts to an int. Floats are cut towards zero; strings are parsed.',
        details: 'A string must be nothing but an optional `-` and digits: no spaces, no decimal point.',
        returns: 'An int.',
        returnType: 'int',
        raises: ['TypeError: the string is not a whole decimal number.'],
        example: 'emit int("42") + 1            # → 43\nemit int(3.9)                 # → 3\nemit int(-3.9)                # → -3',
        see: ['float', 'floor', 'round']
    }),
    b({
        name: 'float',
        category: 'Numbers',
        signatures: ['float(x)'],
        params: [{ name: 'x', doc: 'An int, a string holding a number, or a float.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Converts to a float.',
        returns: 'A float.',
        returnType: 'float',
        raises: ['TypeError: the string is not a number.'],
        example: 'emit float(3)                 # → 3.0\nemit float("1.5")             # → 1.5\nemit float("1e3")             # → 1000.0',
        see: ['int']
    }),
    b({
        name: 'floor',
        category: 'Numbers',
        signatures: ['floor(x)'],
        params: [{ name: 'x', doc: 'A number.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Rounds down, towards minus infinity.',
        returns: 'An int.',
        returnType: 'int',
        example: 'emit floor(2.7)               # → 2\nemit floor(-2.5)              # → -3',
        see: ['ceil', 'round', 'int']
    }),
    b({
        name: 'ceil',
        category: 'Numbers',
        signatures: ['ceil(x)'],
        params: [{ name: 'x', doc: 'A number.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Rounds up, towards plus infinity.',
        returns: 'An int.',
        returnType: 'int',
        example: 'emit ceil(2.1)                # → 3\nemit ceil(-2.5)               # → -2',
        see: ['floor', 'round']
    }),
    b({
        name: 'round',
        category: 'Numbers',
        signatures: ['round(x)'],
        params: [{ name: 'x', doc: 'A number.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Rounds to the nearest whole number; a half goes to the even one.',
        details: 'This is banker\'s rounding: `round(2.5)` is 2 and `round(3.5)` is 4.',
        returns: 'An int.',
        returnType: 'int',
        example: 'emit round(2.4)               # → 2\nemit round(2.5)               # → 2\nemit round(3.5)               # → 4',
        see: ['floor', 'ceil']
    }),
    b({
        name: 'abs',
        category: 'Numbers',
        signatures: ['abs(x)'],
        params: [{ name: 'x', doc: 'A number.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Absolute value. An int stays an int, a float stays a float.',
        returns: 'A number of the same kind as `x`.',
        returnType: 'number',
        example: 'emit abs(-4)                  # → 4\nemit abs(-4.5)                # → 4.5'
    }),
    b({
        name: 'add_wrap',
        category: 'Numbers',
        signatures: ['add_wrap(a, b)'],
        params: [
            { name: 'a', doc: 'An int.' },
            { name: 'b', doc: 'An int.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: '`a + b` that wraps round and never fails.',
        details: 'What goes over 64 bits is dropped, as in C, Go and Java. For hashes and random numbers.',
        returns: 'An int.',
        returnType: 'int',
        raises: ['TypeError: one of them is not an int.'],
        example: 'emit add_wrap(9223372036854775807, 1) # → -9223372036854775808',
        see: ['sub_wrap', 'mul_wrap']
    }),
    b({
        name: 'sub_wrap',
        category: 'Numbers',
        signatures: ['sub_wrap(a, b)'],
        params: [
            { name: 'a', doc: 'An int.' },
            { name: 'b', doc: 'An int.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: '`a - b` that wraps round and never fails.',
        details: 'What goes over 64 bits is dropped, as in C, Go and Java. For hashes and random numbers.',
        returns: 'An int.',
        returnType: 'int',
        raises: ['TypeError: one of them is not an int.'],
        example: 'emit sub_wrap(-9223372036854775807, 2) # → 9223372036854775807',
        see: ['add_wrap', 'mul_wrap']
    }),
    b({
        name: 'mul_wrap',
        category: 'Numbers',
        signatures: ['mul_wrap(a, b)'],
        params: [
            { name: 'a', doc: 'An int.' },
            { name: 'b', doc: 'An int.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: '`a * b` that wraps round and never fails.',
        details: 'What goes over 64 bits is dropped, as in C, Go and Java. For hashes and random numbers.',
        returns: 'An int.',
        returnType: 'int',
        raises: ['TypeError: one of them is not an int.'],
        example: 'emit mul_wrap(4294967296, 4294967297) # → 4294967296',
        see: ['mul_high', 'add_wrap']
    }),
    b({
        name: 'mul_high',
        category: 'Numbers',
        signatures: ['mul_high(a, b)'],
        params: [
            { name: 'a', doc: 'An int.' },
            { name: 'b', doc: 'An int.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'The upper 64 bits of `a * b`: what `mul_wrap` drops.',
        details: 'Both are taken as numbers from 0 to 2^64 - 1, so `-1` is the largest.',
        returns: 'An int.',
        returnType: 'int',
        raises: ['TypeError: one of them is not an int.'],
        example: 'emit mul_high(4294967296, 4294967297) # → 1',
        see: ['mul_wrap']
    }),
    b({
        name: 'sqrt',
        category: 'Numbers',
        signatures: ['sqrt(x)'],
        params: [{ name: 'x', doc: 'A number, zero or more.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Square root.',
        returns: 'A float.',
        returnType: 'float',
        raises: ['ValueError: `x` is negative.'],
        example: 'emit sqrt(16)                 # → 4.0'
    }),
    b({
        name: 'pow',
        category: 'Numbers',
        signatures: ['pow(a, b)'],
        params: [
            { name: 'a', doc: 'The base.' },
            { name: 'b', doc: 'The exponent.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: '`a` to the power `b`. OMG has no `**` operator.',
        details: 'An int raised to a non-negative int stays an int. Anything else gives a float.',
        returns: 'An int or a float.',
        returnType: 'number',
        raises: ['ValueError: the int result does not fit in 64 bits.'],
        example: 'emit pow(2, 10)               # → 1024\nemit pow(2, -1)               # → 0.5\nemit pow(2.0, 3)              # → 8.0'
    }),
    b({
        name: 'log',
        category: 'Numbers',
        signatures: ['log(x)'],
        params: [{ name: 'x', doc: 'A number greater than zero.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Natural logarithm (base e).',
        details: 'For another base, divide: `log(x) / log(10)`.',
        returns: 'A float.',
        returnType: 'float',
        raises: ['ValueError: `x` is zero or negative.'],
        example: 'emit log(1)                   # → 0.0'
    }),
    b({
        name: 'sin',
        category: 'Numbers',
        signatures: ['sin(x)'],
        params: [{ name: 'x', doc: 'An angle in radians.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Sine of an angle in radians.',
        returns: 'A float.',
        returnType: 'float',
        example: 'emit sin(0)                   # → 0.0',
        see: ['cos', 'tan']
    }),
    b({
        name: 'cos',
        category: 'Numbers',
        signatures: ['cos(x)'],
        params: [{ name: 'x', doc: 'An angle in radians.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Cosine of an angle in radians.',
        returns: 'A float.',
        returnType: 'float',
        example: 'emit cos(0)                   # → 1.0',
        see: ['sin', 'tan']
    }),
    b({
        name: 'tan',
        category: 'Numbers',
        signatures: ['tan(x)'],
        params: [{ name: 'x', doc: 'An angle in radians.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Tangent of an angle in radians.',
        returns: 'A float.',
        returnType: 'float',
        example: 'emit tan(0)                   # → 0.0',
        see: ['sin', 'cos']
    }),
    b({
        name: 'float_bits',
        category: 'Numbers',
        signatures: ['float_bits(text)'],
        params: [{ name: 'text', doc: 'A string holding a float, such as `"3.14"`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'The 64 IEEE-754 bits of the float a text stands for, as an int.',
        details: 'The compiler uses it to store float literals. Note that it takes text, not a float.',
        returns: 'An int.',
        returnType: 'int',
        raises: ['ValueError: the text is not a number.'],
        example: 'emit float_bits("1.0")        # → 4607182418800017408',
        see: ['bits_to_float']
    }),
    b({
        name: 'bits_to_float',
        category: 'Numbers',
        signatures: ['bits_to_float(bits)'],
        params: [{ name: 'bits', doc: 'An int holding an IEEE-754 bit pattern.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'The float whose 64 bits are the given int.',
        returns: 'A float.',
        returnType: 'float',
        example: 'emit bits_to_float(4611686018427387904)    # → 2.0',
        see: ['float_bits']
    }),

    // --- Lists and dicts --------------------------------------------------
    b({
        name: 'append',
        category: 'Strings and collections',
        signatures: ['append(list, item)'],
        params: [
            { name: 'list', doc: 'The list or byte list to grow.' },
            { name: 'item', doc: 'The value to add at the end.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Adds an item to the end of a list or a byte list, in place.',
        details: 'Prefer it to `xs := xs + [v]`, which copies the whole list each time.',
        returns: 'Nothing.',
        returnType: 'none',
        raises: [
            'TypeError: the first argument is not a list or a byte list.',
            'ValueError: a byte list is given a number outside 0 to 255 (TypeError for anything that is not an int).'
        ],
        example: 'alloc xs := [1]\nappend(xs, 2)\nemit xs                       # → [1, 2]',
        see: ['list_repeat', 'bytes_repeat']
    }),
    b({
        name: 'list_pop',
        category: 'Strings and collections',
        signatures: ['list_pop(xs)', 'list_pop(xs, index)'],
        params: [
            { name: 'xs', doc: 'The list or byte list to remove an item from.' },
            { name: 'index', doc: 'Position of the item to remove; defaults to the last item. Negative values count from the end.' }
        ],
        minArgs: 1, maxArgs: 2,
        summary: 'Removes and returns an item from a list or byte list, in place.',
        details: 'With one argument, pops the last item in O(1). With an index, removes that slot and shifts later items down.',
        returns: 'The removed item (an int for a byte list).',
        returnType: 'any',
        raises: [
            'IndexError: the list is empty, or `index` is out of range.',
            'TypeError: `xs` is not a list or byte list, or `index` is not an int.'
        ],
        example: 'alloc xs := [10, 20, 30]\nemit list_pop(xs)             # → 30\nemit list_pop(xs, 0)          # → 10\nemit xs                       # → [20]',
        see: ['append', 'list_truncate']
    }),
    b({
        name: 'list_truncate',
        category: 'Strings and collections',
        signatures: ['list_truncate(xs, n)'],
        params: [
            { name: 'xs', doc: 'The list or byte list to shorten.' },
            { name: 'n', doc: 'The new length. Zero or more.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Shortens a list or byte list in place to at most `n` items.',
        details: 'If `n` is greater than or equal to `length(xs)`, the list is left unchanged.',
        returns: 'Nothing.',
        returnType: 'none',
        raises: [
            'ValueError: `n` is negative.',
            'TypeError: `xs` is not a list or byte list, or `n` is not an int.'
        ],
        example: 'alloc xs := [1, 2, 3, 4]\nlist_truncate(xs, 2)\nemit xs                       # → [1, 2]',
        see: ['list_pop', 'append']
    }),
    b({
        name: 'list_join',
        category: 'Strings and collections',
        signatures: ['list_join(parts, sep)'],
        params: [
            { name: 'parts', doc: 'A list of strings to join.' },
            { name: 'sep', doc: 'The separator string placed between items.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Joins a list of strings into one string with `sep` between items.',
        details: 'Computes the total length up front so joining many pieces runs in linear time instead of copying on every `+`. Byte lists are not accepted.',
        returns: 'A string.',
        returnType: 'string',
        raises: ['TypeError: `parts` is not a plain list of strings, or `sep` is not a string.'],
        example: 'emit list_join(["a", "b", "c"], ", ")    # → a, b, c\nemit list_join(["x", "y"], "")           # → xy',
        see: ['str_find', 'append']
    }),
    b({
        name: 'list_repeat',
        category: 'Strings and collections',
        signatures: ['list_repeat(item, count)'],
        params: [
            { name: 'item', doc: 'The value for every slot.' },
            { name: 'count', doc: 'How many slots. Zero or more.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'A new list holding `item` `count` times.',
        details: 'The way to make a buffer of a known size and then fill it by index. Every slot holds the same value: with a list or dict as `item`, all slots share that one object.',
        returns: 'A list.',
        returnType: 'list',
        raises: ['ValueError: `count` is negative.'],
        example: 'emit list_repeat(0, 3)        # → [0, 0, 0]',
        see: ['append', 'bytes_repeat']
    }),
    b({
        name: 'bytes_repeat',
        category: 'Strings and collections',
        signatures: ['bytes_repeat(value, count)'],
        params: [
            { name: 'value', doc: 'The number for every slot: an int from 0 to 255.' },
            { name: 'count', doc: 'How many slots. Zero or more.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'A new byte list holding `value` `count` times.',
        details: 'A byte list is a list that holds only whole numbers from 0 to 255 and spends one byte on each, where a list spends sixteen. Everything that reads a list reads a byte list the same way: indexing, `length`, `for`, slices, `+`, `==`, `emit`. Storing is stricter: `b[i] := v` and `append(b, v)` raise unless `v` is an int from 0 to 255. Use one for pictures, sound, files and anything else that is bytes by nature.',
        returns: 'A byte list.',
        returnType: 'list',
        raises: [
            'ValueError: `count` is negative, or `value` is outside 0 to 255.',
            'TypeError: `value` or `count` is not an int.'
        ],
        example: 'alloc buf := bytes_repeat(0, 4)\nbuf[1] := 255\nemit buf                      # → [0, 255, 0, 0]',
        see: ['to_bytes', 'bytes_copy', 'list_repeat', 'append']
    }),
    b({
        name: 'bytes_shared',
        category: 'Strings and collections',
        signatures: ['bytes_shared(count)'],
        params: [{ name: 'count', doc: 'How many bytes. Zero or more.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'A new byte list of `count` zeros in memory that this program and the copies that `fork()` makes of it afterwards have together.',
        details: 'What one of them writes there, the others see. Nothing says when: tell them over a `tcp_pair()` or a pipe, and what was written before the message is there once it has been read. Its length cannot change. Slices and `+` give ordinary byte lists. On Windows and in JavaScript, where a program cannot be copied, only this program sees it.',
        returns: 'A byte list.',
        returnType: 'list',
        raises: [
            'ValueError: `count` is negative. Later: `append`, `list_pop` and `list_truncate` would change its length.',
            'TypeError: `count` is not an int.'
        ],
        example: 'alloc b := bytes_shared(4)\nb[1] := 255\nemit b                        # → [0, 255, 0, 0]',
        see: ['bytes_repeat', 'fork', 'tcp_pair', 'shared_make']
    }),
    b({
        name: 'shared_make',
        category: 'Strings and collections',
        signatures: ['shared_make(count)'],
        params: [{ name: 'count', doc: 'How many bytes. One or more.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'A new byte list of `count` zeros in memory that other programs of this user can have too, and its number.',
        details: 'Tell the number to the other program, which calls `shared_open(number)`. Call `shared_remove(number)` as soon as it has done so: the memory stays for those who have it, and goes with the last of them. What was never removed stays when all programs have ended. Its length cannot change, and there is no lock, as with `bytes_shared`. Not on Windows, and not in JavaScript.',
        returns: 'The number and the byte list, `[number, bytes]`.',
        returnType: 'list',
        raises: ['ValueError: the system has no such memory, or not as much.', 'TypeError: `count` is not an int.'],
        example: 'alloc made := shared_make(4096)\nemit length(made[1])           # → 4096\nshared_remove(made[0])',
        runnable: false,
        see: ['shared_open', 'shared_remove', 'bytes_shared']
    }),
    b({
        name: 'shared_open',
        category: 'Strings and collections',
        signatures: ['shared_open(number)'],
        params: [{ name: 'number', doc: 'What `shared_make` gave, in this program or another one of this user.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'The bytes that another program made with `shared_make`: what one writes there, the others see.',
        details: 'They are given back when nothing refers to them any more. The X server\'s MIT-SHM uses the same numbers. Not on Windows, and not in JavaScript.',
        returns: 'A byte list whose length cannot change.',
        returnType: 'list',
        raises: ['ValueError: nothing has this number any more, or it belongs to another user.', 'TypeError: `number` is not an int.'],
        example: 'alloc made := shared_make(4)\nalloc b := shared_open(made[0])\nb[1] := 7\nemit made[1]                   # → [0, 7, 0, 0]\nshared_remove(made[0])',
        runnable: false,
        see: ['shared_make', 'shared_remove']
    }),
    b({
        name: 'shared_remove',
        category: 'Strings and collections',
        signatures: ['shared_remove(number)'],
        params: [{ name: 'number', doc: 'What `shared_make` gave.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'From now on nobody can open this memory. It goes when the last program that has it lets go of it.',
        details: 'Not on Windows, and not in JavaScript.',
        returns: '`none`.',
        returnType: 'none',
        raises: ['ValueError: nothing has this number, or it belongs to another user.', 'TypeError: `number` is not an int.'],
        example: 'shared_remove(made[0])',
        runnable: false,
        see: ['shared_make', 'shared_open']
    }),
    b({
        name: 'to_bytes',
        category: 'Strings and collections',
        signatures: ['to_bytes(x)'],
        params: [{ name: 'x', doc: 'A list of ints from 0 to 255, a string, or a byte list.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'A new byte list from a list of numbers, from the UTF-8 bytes of a string, or as a copy of another byte list.',
        details: 'For the way back, `[] + b` is a plain list with the same numbers, and `bytes_to_string(b)` is the text.',
        returns: 'A byte list.',
        returnType: 'list',
        raises: [
            'ValueError: a number in the list is outside 0 to 255.',
            'TypeError: an item of the list is not an int, or `x` is none of the three.'
        ],
        example: 'alloc b := to_bytes([79, 77, 71])\nemit bytes_to_string(b)       # → OMG\nemit b == [79, 77, 71]        # → true',
        see: ['bytes_repeat', 'string_bytes', 'bytes_to_string', 'bytes_copy']
    }),
    b({
        name: 'value_to_bytes',
        category: 'Strings and collections',
        signatures: ['value_to_bytes(value)', 'value_to_bytes(value, classes)'],
        params: [
            { name: 'value', doc: 'Anything but a proc: numbers, strings, lists, dicts, and objects of `classes`.' },
            { name: 'classes', doc: 'A list of the classes whose objects may be in it. The other side gives the same list.' }
        ],
        minArgs: 1, maxArgs: 2,
        summary: 'A value as bytes, to send it to another program or to keep it in a file.',
        details: 'The bytes are the same however the program is run. Lists and dicts are copied; `bytes_to_value` makes new ones.',
        returns: 'A byte list.',
        returnType: 'list',
        raises: [
            'TypeError: there is a proc in it, or an object of a class that is not in `classes`.',
            'ValueError: a list or dict contains itself, or more than 1,000 are in each other.'
        ],
        example: 'alloc b := value_to_bytes({name: "Ada", born: 1815})\nemit bytes_to_value(b).name   # → Ada',
        see: ['bytes_to_value', 'to_bytes', 'tcp_write']
    }),
    b({
        name: 'bytes_to_value',
        category: 'Strings and collections',
        signatures: ['bytes_to_value(bytes)', 'bytes_to_value(bytes, classes)'],
        params: [
            { name: 'bytes', doc: 'What `value_to_bytes` made.' },
            { name: 'classes', doc: 'The list of classes that was given to `value_to_bytes`, in the same order.' }
        ],
        minArgs: 1, maxArgs: 2,
        summary: 'The value that `value_to_bytes` made bytes of.',
        returns: 'The value.',
        returnType: 'any',
        raises: ['ValueError: these are not the bytes of a value.'],
        example: 'emit bytes_to_value(value_to_bytes([1, 2.5, "three"]))   # → [1, 2.5, three]',
        see: ['value_to_bytes']
    }),
    b({
        name: 'bytes_find',
        category: 'Strings and collections',
        signatures: ['bytes_find(b, what)', 'bytes_find(b, what, from)'],
        params: [
            { name: 'b', doc: 'The byte list to look in.' },
            { name: 'what', doc: 'A byte as a number, a text, or a byte list.' },
            { name: 'from', doc: 'Index to start from. Negative values count from the end.' }
        ],
        minArgs: 2, maxArgs: 3,
        summary: 'First index where `what` stands in the byte list `b`, or `-1` if nowhere.',
        details: 'Of a text its UTF-8 is looked for. An empty `what` is found at `from`.',
        returns: 'An int index, or `-1`.',
        returnType: 'int',
        raises: [
            'TypeError: `b` is not a byte list, or `what` is something else.',
            'ValueError: `what` is a number that is no byte.'
        ],
        example: 'alloc b := to_bytes("one, two")\nemit bytes_find(b, 44)        # → 3\nemit bytes_find(b, "two")     # → 5\nemit bytes_find(b, "o", 1)    # → 7',
        see: ['str_find', 'bytes_copy']
    }),
    b({
        name: 'bytes_copy',
        category: 'Strings and collections',
        signatures: ['bytes_copy(src, from, dst, to, count)'],
        params: [
            { name: 'src', doc: 'The byte list to copy from.' },
            { name: 'from', doc: 'Index of the first byte to copy.' },
            { name: 'dst', doc: 'The byte list to copy into. It may be `src` itself.' },
            { name: 'to', doc: 'Index in `dst` where the first byte goes.' },
            { name: 'count', doc: 'How many bytes.' }
        ],
        minArgs: 5, maxArgs: 5,
        summary: 'Copies a run of bytes from one byte list into another, in place.',
        details: 'One call in place of a loop that stores byte by byte, and many times as fast. Nothing grows: both runs must lie inside their lists, and indexes do not count from the end. The two lists may be the same and the runs may overlap; the result is as if the bytes were read first and written after.',
        returns: 'Nothing.',
        returnType: 'none',
        raises: [
            'IndexError: a run starts below 0 or reaches past the end of its list.',
            'ValueError: `count` is negative.',
            'TypeError: `src` or `dst` is not a byte list, or a number is not an int.'
        ],
        example: 'alloc row := to_bytes([1, 2, 3, 4])\nalloc pic := bytes_repeat(0, 8)\nbytes_copy(row, 0, pic, 2, 4)\nemit pic                      # → [0, 0, 1, 2, 3, 4, 0, 0]',
        see: ['bytes_repeat', 'to_bytes']
    }),
    b({
        name: 'dict_keys',
        category: 'Strings and collections',
        signatures: ['dict_keys(d)'],
        params: [{ name: 'd', doc: 'A dict or a frozen dict.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'The keys of a dict, in the order they were added.',
        details: 'To walk a dict: `for k in dict_keys(d) { ... }`.',
        returns: 'A list of strings.',
        returnType: 'list',
        raises: ['TypeError: `d` is not a dict.'],
        example: 'emit dict_keys({b: 1, a: 2})  # → [b, a]',
        see: ['has_key']
    }),
    b({
        name: 'has_key',
        category: 'Strings and collections',
        signatures: ['has_key(d, key)'],
        params: [
            { name: 'd', doc: 'A dict. Anything else gives `false`.' },
            { name: 'key', doc: 'The key to look for. Turned into a string, like every dict key.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Whether a dict has the key.',
        details: 'Reading a missing key with `d[k]` or `d.k` raises a KeyError, so check first.',
        returns: 'A bool.',
        returnType: 'bool',
        example: 'alloc d := {a: 1}\nemit has_key(d, "a")          # → true\nemit has_key(d, "b")          # → false',
        see: ['dict_keys']
    }),
    b({
        name: 'dict_delete',
        category: 'Strings and collections',
        signatures: ['dict_delete(d, k)'],
        params: [
            { name: 'd', doc: 'The dict to remove an entry from.' },
            { name: 'k', doc: 'The key to remove. Turned into a string, like every dict key.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Removes a key from a dict in place, preserving the order of the rest.',
        details: 'Returns `true` if the key was present and removed, or `false` if it was not in the dict.',
        returns: 'A bool.',
        returnType: 'bool',
        raises: [
            'TypeError: `d` is not a dict.',
            'FrozenWriteError: `d` is a frozen dict.'
        ],
        example: 'alloc d := {a: 1, b: 2}\nemit dict_delete(d, "a")      # → true\nemit dict_delete(d, "z")      # → false\nemit dict_keys(d)             # → [b]',
        see: ['dict_keys', 'has_key', 'freeze']
    }),
    b({
        name: 'freeze',
        category: 'Strings and collections',
        signatures: ['freeze(d)'],
        params: [{ name: 'd', doc: 'A dict.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'A read-only copy of a dict.',
        details: 'Writing to a frozen dict raises a FrozenWriteError. Only the top level is frozen: values inside can still change. Module aliases are frozen dicts, and `return freeze({push: push, pop: pop})` is the usual way to hand out an object made of closures.',
        returns: 'A frozen dict.',
        returnType: 'frozen dict',
        raises: ['TypeError: `d` is not a dict.'],
        example: 'alloc point := freeze({x: 1, y: 2})\nemit point.x                  # → 1\ntry {\n    point.x := 5\n} except err {\n    emit "read-only"          # → read-only\n}'
    }),

    // --- Files --------------------------------------------------------------
    b({
        name: 'read_file',
        category: 'Files',
        signatures: ['read_file(path)'],
        params: [{ name: 'path', doc: 'A file path. A relative one is looked up from `current_dir`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Reads a whole text file.',
        returns: 'The contents, as a string.',
        returnType: 'string',
        raises: ['FileError: the file cannot be read; `FileError.NotFound` when it is not there.'],
        example: 'if file_exists("notes.txt") {\n    alloc text := read_file("notes.txt")\n    emit length(text)\n}',
        see: ['file_open', 'file_exists']
    }),
    b({
        name: 'file_open',
        category: 'Files',
        signatures: ['file_open(path, mode)', 'file_open(path, mode, permissions)'],
        params: [
            { name: 'path', doc: 'A file path. A relative one is looked up from `current_dir`.' },
            { name: 'mode', doc: '`"r"` read, `"w"` write (starts empty), `"a"` append. Add `b` for bytes: `"rb"`, `"wb"`, `"ab"`. `"rb+"` and `"wb+"` read and write. `"x"`, `"xb"` and `"xb+"` make a file that must not be there yet.' },
            { name: 'permissions', doc: 'Those of a file that this makes, such as `0o600`, less what `umask` holds back. `0o666` when left out. Windows does not keep them.' }
        ],
        minArgs: 2, maxArgs: 3,
        summary: 'Opens a file and returns a handle for the other `file_*` builtins.',
        details: 'Text modes read and write strings. Binary modes read and write lists of bytes (ints 0 to 255). Close the handle with `file_close` when done. The paths `/dev/stdin`, `/dev/stdout` and `/dev/stderr` give another handle for a stream of the program itself, on every system, and `/dev/fd/5` one for descriptor 5 if the program was started with it.',
        returns: 'An int handle.',
        returnType: 'int',
        raises: [
            'FileError: the file cannot be opened: `.NotFound`, `.Exists`, `.Denied`, `.WrongKind` for a folder.',
            'FileError.Limit: too many files are open.',
            'ValueError: there is no such mode.'
        ],
        example: 'alloc h := file_open("greeting.txt", "w")\nfile_write(h, "hi from OMG\\n")\nfile_close(h)',
        runnable: false,
        see: ['file_read', 'file_write', 'file_close', 'read_file']
    }),
    b({
        name: 'file_read',
        category: 'Files',
        signatures: ['file_read(handle)', 'file_read(handle, max)'],
        params: [
            { name: 'handle', doc: 'A handle from `file_open`.' },
            { name: 'max', doc: 'Read at most this many bytes, from where the handle stands.' }
        ],
        minArgs: 1, maxArgs: 2,
        summary: 'Reads from an open file: everything that is left, or at most `max` bytes.',
        details: 'A text-mode handle gives a string, a binary one a byte list. At the end of the file the result is empty.',
        returns: 'A string or a byte list.',
        returnType: 'any',
        raises: [
            'FileError: the disk or the device cannot be read.',
            'ValueError: the handle is not open, or only to write.'
        ],
        example: 'alloc h := file_open("photo.jpg", "rb")\nalloc first := file_read(h, 16)\nfile_close(h)',
        runnable: false,
        see: ['file_open', 'file_seek']
    }),
    b({
        name: 'file_write',
        category: 'Files',
        signatures: ['file_write(handle, data)'],
        params: [
            { name: 'handle', doc: 'A handle from `file_open`, opened for writing.' },
            { name: 'data', doc: 'A string for a text handle; a byte list or a list of bytes for a binary one.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Writes to an open file.',
        returns: 'The number of bytes written.',
        returnType: 'int',
        raises: [
            'FileError: it could not be written; `FileError.Full` when the disk is full.',
            'ValueError: the handle is not open, or only to read.'
        ],
        example: 'alloc h := file_open("log.txt", "a")\nfile_write(h, "one more line\\n")\nfile_close(h)',
        runnable: false,
        see: ['file_open']
    }),
    b({
        name: 'file_seek',
        category: 'Files',
        signatures: ['file_seek(handle, offset)'],
        params: [
            { name: 'handle', doc: 'A handle from `file_open`.' },
            { name: 'offset', doc: 'Byte position, counted from the start of the file.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Moves an open file to a byte position.',
        returns: 'The new position.',
        returnType: 'int',
        example: 'alloc h := file_open("data.bin", "rb")\nfile_seek(h, 128)\nalloc block := file_read(h, 64)\nfile_close(h)',
        runnable: false,
        see: ['file_tell']
    }),
    b({
        name: 'file_tell',
        category: 'Files',
        signatures: ['file_tell(handle)'],
        params: [{ name: 'handle', doc: 'A handle from `file_open`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'The current byte position in an open file.',
        returns: 'An int.',
        returnType: 'int',
        see: ['file_seek'],
        example: 'alloc h := file_open("notes.txt", "w")\nfile_write(h, "hello")\nemit file_tell(h)             # → 5\nfile_close(h)'
    }),
    b({
        name: 'file_close',
        category: 'Files',
        signatures: ['file_close(handle)'],
        params: [{ name: 'handle', doc: 'A handle from `file_open`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Closes an open file.',
        returns: 'Nothing.',
        returnType: 'none',
        see: ['file_open'],
        example: 'alloc h := file_open("notes.txt", "w")\nfile_write(h, "saved")\nfile_close(h)\nemit read_file("notes.txt")   # → saved'
    }),
    b({
        name: 'file_exists',
        category: 'Files',
        signatures: ['file_exists(path)'],
        params: [{ name: 'path', doc: 'A file or directory path.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Whether something exists at the path (a file or a directory).',
        returns: 'A bool.',
        returnType: 'bool',
        example: 'if file_exists("config.omg") {\n    emit "found it"\n}',
        see: ['is_dir']
    }),
    b({
        name: 'file_size',
        category: 'Files',
        signatures: ['file_size(path)'],
        params: [{ name: 'path', doc: 'A file path.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'A file\'s length in bytes.',
        returns: 'An int.',
        returnType: 'int',
        raises: ['FileError: `FileError.NotFound` when there is nothing at the path.'],
        see: ['file_mtime', 'file_exists'],
        example: 'alloc h := file_open("notes.txt", "w")\nfile_write(h, "hello")\nfile_close(h)\nemit file_size("notes.txt")   # → 5'
    }),
    b({
        name: 'file_mtime',
        category: 'Files',
        signatures: ['file_mtime(path)'],
        params: [{ name: 'path', doc: 'A file path.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'When a file was last changed, in milliseconds since 1970.',
        details: 'On the same clock as `time_ms`.',
        returns: 'An int.',
        returnType: 'int',
        raises: ['FileError: `FileError.NotFound` when there is nothing at the path.'],
        see: ['file_size', 'time_ms'],
        example: 'alloc h := file_open("notes.txt", "w")\nfile_close(h)\nalloc age := time_ms() - file_mtime("notes.txt")\nemit age < 5000               # → true'
    }),
    b({
        name: 'file_set_mtime',
        category: 'Files',
        signatures: ['file_set_mtime(path, ms)'],
        params: [
            { name: 'path', doc: 'A file or directory.' },
            { name: 'ms', doc: 'Milliseconds since 1970, as `time_ms()` and `file_mtime(path)` give them.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Sets when a file was last written.',
        returns: '`none`.',
        returnType: 'none',
        raises: ['FileError: there is nothing at the path (`.NotFound`), or it belongs to somebody else (`.Denied`).'],
        see: ['file_mtime', 'file_info'],
        example: 'file_set_mtime("copy.txt", file_mtime("notes.txt"))',
        runnable: false
    }),
    b({
        name: 'file_set_times',
        category: 'Files',
        signatures: ['file_set_times(path, read, written)', 'file_set_times(path, read, written, follow)'],
        params: [
            { name: 'path', doc: 'A file or directory.' },
            { name: 'read', doc: 'When it was read last, in milliseconds since 1970, or `none` to leave that.' },
            { name: 'written', doc: 'When it was written last, or `none`.' },
            { name: 'follow', doc: '`false` for the times of a link itself, not of what it leads to.' }
        ],
        minArgs: 3, maxArgs: 4,
        summary: 'Sets when a file was last read and written.',
        returns: '`none`.',
        returnType: 'none',
        raises: ['FileError: there is nothing at the path (`.NotFound`), or it belongs to somebody else (`.Denied`).'],
        see: ['file_set_mtime', 'file_info'],
        example: 'file_set_times("copy.txt", none, file_mtime("notes.txt"))',
        runnable: false
    }),
    b({
        name: 'file_truncate',
        category: 'Files',
        signatures: ['file_truncate(handle, size)'],
        params: [
            { name: 'handle', doc: 'A file that is open for writing.' },
            { name: 'size', doc: 'How many bytes it has afterwards.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Cuts a file to a length, or makes it that long with zeros.',
        details: 'Where the handle stands stays the same.',
        returns: '`none`.',
        returnType: 'none',
        raises: [
            'ValueError: the file was opened only to read, or `size` is negative.',
            'FileError: the disk is full (`.Full`), or it is no file on a disk.'
        ],
        see: ['file_open', 'file_seek'],
        example: 'alloc h := file_open("data.bin", "rb+")\nfile_truncate(h, 1024)\nfile_close(h)',
        runnable: false
    }),
    b({
        name: 'file_sync',
        category: 'Files',
        signatures: ['file_sync(handle)'],
        params: [
            { name: 'handle', doc: 'An open file, or a folder from `open_dir`.' }
        ],
        minArgs: 1, maxArgs: 1,
        summary: 'Waits until the disk has what was written to a file.',
        details: 'For a folder it waits for the names in it, such as after `file_rename`.',
        returns: '`none`.',
        returnType: 'none',
        raises: ['FileError: the disk has a fault (`.Damaged`) or is full (`.Full`).'],
        see: ['disk_sync', 'file_close', 'open_dir'],
        example: 'alloc h := file_open("new", "w")\nfile_write(h, "important")\nfile_sync(h)\nfile_close(h)\nfile_rename("new", "settings")',
        runnable: false
    }),
    b({
        name: 'disk_sync',
        category: 'Files',
        signatures: ['disk_sync()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'Waits until all disks have everything that was written.',
        details: 'Not on Windows.',
        returns: '`none`.',
        returnType: 'none',
        see: ['file_sync'],
        example: 'disk_sync()',
        runnable: false
    }),
    b({
        name: 'make_hard_link',
        category: 'Files',
        signatures: ['make_hard_link(old, new)'],
        params: [
            { name: 'old', doc: 'A file.' },
            { name: 'new', doc: 'One more name for it, on the same disk.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Gives a file a second name.',
        details: 'Both are as much its name. The file is gone when the last name is removed.',
        returns: '`none`.',
        returnType: 'none',
        raises: ['FileError: there is nothing at `old` (`.NotFound`), something at `new` (`.Exists`), or it is a folder (`.Denied`).'],
        see: ['make_link', 'file_info'],
        example: 'make_hard_link("notes.txt", "same.txt")\nemit file_info("notes.txt").links   # → 2',
        runnable: false
    }),
    b({
        name: 'make_fifo',
        category: 'Files',
        signatures: ['make_fifo(path, permissions)'],
        params: [
            { name: 'path', doc: 'Where it is to be.' },
            { name: 'permissions', doc: 'Who may use it, such as `0o600`, less what `umask` holds back.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Makes a pipe with a name.',
        details: 'What one program writes to it another one reads. Opening it waits for somebody at the other end. Not on Windows.',
        returns: '`none`.',
        returnType: 'none',
        raises: ['FileError: something is there already (`.Exists`), or Windows has none (`.Unsupported`).'],
        see: ['file_open', 'process_start'],
        example: 'make_fifo("orders", 0o600)',
        runnable: false
    }),
    b({
        name: 'file_set_owner',
        category: 'Files',
        signatures: ['file_set_owner(path, uid, gid)'],
        params: [
            { name: 'path', doc: 'A file, a directory or a link. A link is given away itself, not what it leads to.' },
            { name: 'uid', doc: 'The number of the user, or -1 to leave it as it is.' },
            { name: 'gid', doc: 'The number of the group, or -1 to leave it as it is.' }
        ],
        minArgs: 3, maxArgs: 3,
        summary: 'Sets whom a file belongs to.',
        details: 'Only root may give a file to another user.',
        returns: '`none`.',
        returnType: 'none',
        raises: ['FileError: there is nothing at the path (`.NotFound`), this user may not do it (`.Denied`), or the program runs on Windows (`.Unsupported`).'],
        see: ['file_info', 'chmod', 'user_ids'],
        example: 'file_set_owner("/home/ada/notes.txt", 1000, 1000)',
        runnable: false
    }),
    b({
        name: 'file_info',
        category: 'Files',
        signatures: ['file_info(path)', 'file_info(path, follow)'],
        params: [
            { name: 'path', doc: 'A path.' },
            { name: 'follow', doc: '`true` to tell what a link leads to. A link is a link without it.' }
        ],
        minArgs: 1, maxArgs: 2,
        summary: 'What is at a path: its kind, size, age and permissions.',
        returns: 'A dict with `kind` (`"file"`, `"dir"`, `"link"` or `"other"`), `size` in bytes, `mtime` in milliseconds since 1970, `mode`, the permission bits, `uid` and `gid`, its owner and group, and `links`, how many names it has; `dev` and `inode`, the same for two names of one file; `blocks` of 512 bytes, the room it takes; `atime` and `ctime`, the last read and the last change of any sort; `special`, which for `"other"` is `"char"`, `"block"`, `"pipe"` or `"socket"`; `rdev`, the number of a device; `block_size`, how many bytes are best read or written at once. `none` when nothing is there.',
        returnType: 'dict',
        see: ['is_dir', 'file_size', 'file_mtime', 'chmod'],
        example: 'emit file_info(".").kind               # → dir\nemit file_info("no/such/file") == none  # → true'
    }),
    b({
        name: 'is_dir',
        category: 'Files',
        signatures: ['is_dir(path)'],
        params: [{ name: 'path', doc: 'A path.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Whether the path is a directory.',
        returns: 'A bool. `false` when nothing is there.',
        returnType: 'bool',
        see: ['read_dir', 'file_exists'],
        example: 'emit is_dir(".")              # → true\nemit is_dir("no/such/place")  # → false'
    }),
    b({
        name: 'read_dir',
        category: 'Files',
        signatures: ['read_dir(path)'],
        params: [{ name: 'path', doc: 'A directory path.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'The names in a directory, sorted, without `.` and `..`.',
        returns: 'A list of strings.',
        returnType: 'list',
        raises: ['FileError: there is no such folder (`.NotFound`), it is a file (`.WrongKind`), or this user may not list it (`.Denied`).'],
        example: 'for name in read_dir(".") {\n    emit name\n}',
        runnable: false,
        see: ['is_dir']
    }),
    b({
        name: 'make_dir',
        category: 'Files',
        signatures: ['make_dir(path)'],
        params: [{ name: 'path', doc: 'The directory to create.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Creates a directory and any missing parents (like `mkdir -p`).',
        returns: '`true`, also when the directory was already there.',
        returnType: 'bool',
        raises: ['FileError: a file is in the way (`.Exists`), or this user may not do it (`.Denied`).'],
        example: 'make_dir("build/out/logs")\nemit is_dir("build/out")      # → true'
    }),
    b({
        name: 'open_dir',
        category: 'Files',
        signatures: ['open_dir(path)'],
        params: [{ name: 'path', doc: 'A directory.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Opens a folder, for names in it that nobody can lead elsewhere.',
        details: 'Every builtin that takes the path of a file also takes `[folder, name]`: the thing called `name` in the open folder. It is one name, or `"."` for the folder itself, and a link of that name is not followed. A program that goes through folders to which others can write stays in them this way.',
        returns: 'A handle. Close it with `file_close`.',
        returnType: 'int',
        raises: ['FileError: there is nothing at the path (`.NotFound`), or it is a file (`.WrongKind`).'],
        platform: 'On Windows nobody can rename or remove the folder while it is open. In JavaScript only Linux keeps hold of the folder; elsewhere its path is looked up again.',
        see: ['read_dir', 'file_open', 'file_close'],
        example: 'make_dir("logs")\nalloc folder := open_dir("logs")\nfile_close(file_open([folder, "today"], "w"))\nemit read_dir([folder, "."])  # → [today]\nfile_close(folder)'
    }),
    b({
        name: 'remove_dir',
        category: 'Files',
        signatures: ['remove_dir(path)'],
        params: [{ name: 'path', doc: 'An empty directory.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Deletes an empty directory.',
        details: '`remove_tree` of `std/files` deletes one with everything in it.',
        returns: '`none`.',
        returnType: 'none',
        raises: ['FileError: it is not empty (`.NotEmpty`), a file (`.WrongKind`), or not there (`.NotFound`).'],
        see: ['make_dir', 'file_remove'],
        example: 'make_dir("build/tmp")\nremove_dir("build/tmp")\nemit is_dir("build/tmp")      # → false'
    }),
    b({
        name: 'make_link',
        category: 'Files',
        signatures: ['make_link(target, path)'],
        params: [
            { name: 'target', doc: 'Where the link leads. It is kept as it is written: a relative path counts from the directory of the link. Nothing has to be there.' },
            { name: 'path', doc: 'Where the link is made.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Makes a symbolic link.',
        returns: '`none`.',
        returnType: 'none',
        raises: ['FileError: there is something at the path already (`.Exists`), or a link cannot be made there.'],
        platform: 'On Windows it needs the right to make links, which everybody has in Developer Mode.',
        see: ['link_target', 'file_info'],
        example: 'make_link("notes.txt", "latest")\nemit link_target("latest")   # → notes.txt',
        runnable: false
    }),
    b({
        name: 'link_target',
        category: 'Files',
        signatures: ['link_target(path)'],
        params: [{ name: 'path', doc: 'A link.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'What a symbolic link leads to, as it was written.',
        returns: 'A string.',
        returnType: 'string',
        raises: ['FileError: there is nothing at the path (`.NotFound`), or it is no link (`.WrongKind`).'],
        see: ['make_link', 'file_info'],
        example: 'if file_info("latest").kind == "link" {\n    emit link_target("latest")\n}',
        runnable: false
    }),
    b({
        name: 'disk_space',
        category: 'Files',
        signatures: ['disk_space(path)'],
        params: [{ name: 'path', doc: 'A file or directory on the disk.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'How large a disk is, and how full.',
        returns: 'A dict with `total`, `used` and `free`, in bytes. `free` is what this user can still write. `files` and `files_free` tell how many files the disk can hold and can still take (0 where there is no limit), `block_size` the bytes in one of its blocks.',
        returnType: 'dict',
        raises: ['FileError: `FileError.NotFound` when there is no such path.'],
        see: ['file_info', 'file_size'],
        example: 'emit disk_space(".").free // 1000000000 + " GB free"'
    }),
    b({
        name: 'umask',
        category: 'Files',
        signatures: ['umask()', 'umask(mask)'],
        params: [{ name: 'mask', doc: 'Permission bits, 0 to `0o777`. Left out, nothing changes.' }],
        minArgs: 0, maxArgs: 1,
        summary: 'The permissions that a new file does not get.',
        details: 'With `0o077` only the owner can read and write new files. On Windows the mask is always 0.',
        returns: 'The mask before the call.',
        returnType: 'int',
        raises: ['ValueError: the mask is out of range.'],
        see: ['chmod', 'file_info'],
        example: 'alloc before := umask(0o077)\nfile_close(file_open("secret.txt", "w"))\numask(before)'
    }),
    b({
        name: 'chmod',
        category: 'Files',
        signatures: ['chmod(path, mode)'],
        params: [
            { name: 'path', doc: 'A file path.' },
            { name: 'mode', doc: 'Permission bits as an int. 493 is `rwxr-xr-x` (octal 755); 420 is `rw-r--r--` (octal 644).' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Sets a file\'s permission bits.',
        returns: '`true`.',
        returnType: 'bool',
        platform: 'On Windows it only checks that the file exists.',
        example: 'alloc h := file_open("run.sh", "w")\nfile_write(h, "echo hi\\n")\nfile_close(h)\n# rwxr-xr-x, which other languages write as 0755\nemit chmod("run.sh", 0b111101101)     # → true'
    }),
    b({
        name: 'file_remove',
        category: 'Files',
        signatures: ['file_remove(path)'],
        params: [{ name: 'path', doc: 'A file path to delete.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Deletes a file at the given path.',
        details: 'Removes a regular file. Check `file_exists` first if the file may be absent, or catch `FileError.NotFound` with `try`.',
        returns: 'Nothing (`none`).',
        returnType: 'none',
        raises: [
            'TypeError: `path` is not a string.',
            'FileError: there is nothing at the path (`.NotFound`), it is a folder (`.WrongKind`), or this user may not remove it (`.Denied`).'
        ],
        example: 'alloc h := file_open("tmp.txt", "w")\nfile_close(h)\nfile_remove("tmp.txt")\nemit file_exists("tmp.txt")   # → false',
        see: ['file_rename', 'file_exists', 'file_open']
    }),
    b({
        name: 'file_rename',
        category: 'Files',
        signatures: ['file_rename(old_path, new_path)'],
        params: [
            { name: 'old_path', doc: 'Path of the existing file to rename or move.' },
            { name: 'new_path', doc: 'Destination path. An existing file there is replaced.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Renames or moves a file, replacing an existing file at the destination.',
        details: 'If `new_path` already exists as a file, it is replaced. Catch `FileError` with `try` if the source is missing or the move fails.',
        returns: 'Nothing (`none`).',
        returnType: 'none',
        raises: [
            'TypeError: `old_path` or `new_path` is not a string.',
            'FileError: there is nothing at `old_path` (`.NotFound`), or `new_path` is on another disk (`.OtherDisk`).'
        ],
        example: 'alloc h := file_open("old.txt", "w")\nfile_write(h, "hi")\nfile_close(h)\nfile_rename("old.txt", "new.txt")\nemit read_file("new.txt")     # → hi',
        see: ['file_remove', 'file_exists', 'file_open']
    }),

    // --- Console ------------------------------------------------------------
    b({
        name: 'print',
        category: 'Console',
        signatures: ['print(text)'],
        params: [{ name: 'text', doc: 'A string. To print another value, join it to one: `print("" + n)`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Writes a string to standard output with no newline after it.',
        details: '`emit` prints any value and ends the line; `print` is for prompts, progress and screen drawing.',
        returns: 'Nothing.',
        returnType: 'none',
        raises: ['TypeError: `text` is not a string.'],
        example: 'print("loading")\nprint("...")\nemit " done"                  # → loading... done'
    }),
    b({
        name: 'stdin_readline',
        category: 'Console',
        signatures: ['stdin_readline()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'Reads the next line of standard input, without its line end.',
        returns: 'A string, or `false` when the input has ended.',
        returnType: 'any',
        example: 'print("name? ")\nalloc name := stdin_readline()\nif name == false {\n    name := "stranger"\n}\nemit "hello, " + name',
        runnable: false,
        see: ['stdin_read']
    }),
    b({
        name: 'stdin_read',
        category: 'Console',
        signatures: ['stdin_read()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'Reads all of standard input, up to its end, as one string.',
        returns: 'A string; empty when there is no input.',
        returnType: 'string',
        see: ['stdin_readline', 'stdin_read_bytes'],
        example: '# cat notes.txt | omg count.omg\nalloc text := stdin_read()\nemit length(text) + " characters"'
    }),
    b({
        name: 'stdin_read_bytes',
        category: 'Console',
        signatures: ['stdin_read_bytes()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'Reads all of standard input, up to its end, as a byte list.',
        returns: 'A byte list.',
        returnType: 'list',
        see: ['stdin_read'],
        example: '# omg size.omg < photo.jpg\nalloc data := stdin_read_bytes()\nemit length(data) + " bytes"'
    }),
    b({
        name: 'terminal_size',
        category: 'Console',
        signatures: ['terminal_size(terminal)'],
        params: [{ name: 'terminal', doc: '0 for the one behind standard input, 1 for standard output, 2 for standard error; the `pty` of a program that was started; or a path such as `"/dev/tty"`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'How large a terminal is.',
        returns: '`[rows, columns]`, or `none` when it is no terminal.',
        returnType: 'list',
        see: ['stdin_set_raw', 'terminal_settings'],
        example: 'alloc size := terminal_size(1)\nemit size == none ? "no terminal" : size[1] + " columns"'
    }),
    b({
        name: 'terminal_settings',
        category: 'Console',
        signatures: ['terminal_settings(terminal)', 'terminal_settings(terminal, changes)'],
        params: [
            { name: 'terminal', doc: '0, 1 or 2 for the one behind standard input, output or errors; the `pty` of a program that was started; or a path such as `"/dev/tty"`.' },
            { name: 'changes', doc: 'A dict with any of `input`, `output`, `control`, `local` and `chars`.' }
        ],
        minArgs: 1, maxArgs: 2,
        summary: 'How a terminal treats what is typed and written, or changes it.',
        details: 'The settings are what the system calls `c_iflag`, `c_oflag`, `c_cflag`, `c_lflag` and `c_cc`; its manual page `termios` explains the bits, which differ between Linux and macOS. They stay when the program ends.',
        returns: 'A dict of four ints and a byte list, or `none` when it is no terminal; nothing after a change.',
        returnType: 'dict',
        raises: [
            'ValueError: there is no such setting, or no such terminal.',
            'SystemError.WrongKind: what the handle or the path means is no terminal.'
        ],
        platform: 'Not on Windows, where it raises SystemError.Unsupported.',
        see: ['stdin_set_raw', 'terminal_size'],
        example: 'alloc was := terminal_settings(0)\nterminal_settings(0, {local: was.local & ~8})     # do not show what is typed\nalloc password := stdin_readline()\nterminal_settings(0, was)',
        runnable: false
    }),
    b({
        name: 'stdin_set_raw',
        category: 'Console',
        signatures: ['stdin_set_raw(on)'],
        params: [{ name: 'on', doc: '`true` to read keys as they are pressed, with no echo; `false` to go back to line input.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Switches the terminal between line input and key-by-key input.',
        details: 'Games use it with `stdin_read_key`. Switch it off again before the program ends, or the terminal stays that way.',
        returns: 'Nothing.',
        returnType: 'none',
        raises: ['TypeError: `on` is not a bool.'],
        example: 'stdin_set_raw(true)\nalloc key := false\nloop key == false {\n    key := stdin_read_key()\n    sleep_ms(10)\n}\nstdin_set_raw(false)\nemit "you pressed " + key',
        runnable: false,
        see: ['stdin_read_key']
    }),
    b({
        name: 'stdin_read_key',
        category: 'Console',
        signatures: ['stdin_read_key()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'One byte of keyboard input if a key is waiting; it never waits.',
        details: 'Arrow keys and other special keys arrive as several bytes, one per call, starting with escape (code 27).',
        returns: 'A one-character string, or `false` when nothing is waiting.',
        returnType: 'any',
        see: ['stdin_set_raw'],
        example: 'alloc key := stdin_read_key()\nif key == false {\n    emit "no key waiting"\n} else {\n    emit "key code " + ascii(key)\n}'
    }),

    // --- Time ---------------------------------------------------------------
    b({
        name: 'time_ms',
        category: 'Time and process',
        signatures: ['time_ms()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'The current time, in milliseconds since 1970.',
        details: 'It jumps when somebody sets the clock. To time something, use `clock_ms`.',
        returns: 'An int.',
        returnType: 'int',
        example: 'alloc born := 946684800000    # 2000-01-01\nemit time_ms() > born    # → true',
        see: ['clock_ms', 'sleep_ms', 'time_zone']
    }),
    b({
        name: 'time_zone',
        category: 'Time and process',
        signatures: ['time_zone()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'The time zone of this machine, as the variable `TZ` would say it.',
        details: 'A name (`Europe/Berlin`), a rule (`CET-1CEST,M3.5.0,M10.5.0/3`), or a colon and the file that has it (`:/etc/localtime`). The variable `TZ` itself is not looked at. The module `std/time` turns all of them into dates.',
        returns: 'A string.',
        returnType: 'string',
        example: 'emit time_zone()',
        runnable: false,
        see: ['time_ms', 'env_get']
    }),
    b({
        name: 'time_set',
        category: 'Time and process',
        signatures: ['time_set(ms)'],
        params: [{ name: 'ms', doc: 'The time, in milliseconds since 1970, as `time_ms` gives it: up to the end of the year 9999.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Sets the clock of the machine.',
        details: 'Every program sees the new time. The system lets only an administrator do that. `clock_ms` goes on as if nothing had happened.',
        returns: 'Nothing.',
        returnType: 'none',
        raises: [
            'ValueError: the time is out of range.',
            'SystemError.Denied: this user may not set the clock.'
        ],
        example: '# five minutes on\ntry {\n    time_set(time_ms() + 5 * 60 * 1000)\n} except err {\n    emit err\n}',
        runnable: false,
        see: ['time_ms', 'clock_ms']
    }),
    b({
        name: 'clock_ms',
        category: 'Time and process',
        signatures: ['clock_ms()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'Milliseconds on a clock that nobody sets and that never goes back.',
        details: 'It counts from a moment that means nothing, so only the difference of two readings says something: how long something took, or until when to wait.',
        returns: 'An int.',
        returnType: 'int',
        example: 'alloc started := clock_ms()\nsleep_ms(20)\nemit clock_ms() - started >= 20    # → true',
        see: ['time_ms', 'sleep_ms']
    }),
    b({
        name: 'time_us',
        category: 'Time and process',
        signatures: ['time_us()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'The time of day in microseconds since 1970.',
        returns: 'An int.',
        returnType: 'int',
        platform: 'In JavaScript it moves in steps of a millisecond.',
        example: 'emit time_us() > 1700000000000000    # → true',
        see: ['time_ms', 'clock_us']
    }),
    b({
        name: 'clock_us',
        category: 'Time and process',
        signatures: ['clock_us()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'Microseconds on a clock that nobody sets and that never goes back.',
        details: 'As `clock_ms`, for what takes less than a millisecond.',
        returns: 'An int.',
        returnType: 'int',
        example: 'alloc started := clock_us()\nsleep_ms(20)\nemit clock_us() - started >= 20000    # → true',
        see: ['clock_ms', 'time_us']
    }),
    b({
        name: 'clock_adjust',
        category: 'Time and process',
        signatures: ['clock_adjust(changes)'],
        params: [{ name: 'changes', doc: 'A dict with any of `offset`, `freq`, `maxerror`, `esterror`, `status`, `constant`, `tai`, `tick` and `jump`. `{}` only asks.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'How the system steers its clock, for a program that keeps the time.',
        details: 'What Linux calls adjtimex. Times are in microseconds, `freq` in ppm times 65536. `jump` moves the clock by so much at once. Everybody may ask; only an administrator may change something.',
        returns: 'A dict: `state`, `offset`, `freq`, `maxerror`, `esterror`, `status`, `constant`, `tai`, `tick`, `time` (the time of day) and `raw` (a clock that nobody steers, read right after it).',
        returnType: 'dict',
        raises: [
            'ValueError: there is no such thing to change.',
            'SystemError: this user may not (`.Denied`), or the system has nothing like it (`.Unsupported`).'
        ],
        platform: 'Linux only.',
        example: 'emit clock_adjust({}).maxerror',
        runnable: false,
        see: ['time_set', 'time_us']
    }),
    b({
        name: 'sleep_ms',
        category: 'Time and process',
        signatures: ['sleep_ms(ms)'],
        params: [{ name: 'ms', doc: 'How long to pause, in milliseconds.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Pauses the program.',
        returns: 'Nothing.',
        returnType: 'none',
        see: ['time_ms'],
        example: 'alloc start := time_ms()\nsleep_ms(50)\nemit time_ms() - start >= 50  # → true'
    }),

    // --- Process ------------------------------------------------------------
    b({
        name: 'exit',
        category: 'Time and process',
        signatures: ['exit(code)'],
        params: [{ name: 'code', doc: 'The exit status. 0 means success.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Ends the program at once with an exit status.',
        details: 'Nothing after it runs, and `try` does not catch it.',
        returns: 'Does not return.',
        returnType: 'never',
        example: 'if length(args) < 2 {\n    emit "usage: tool <file>"\n    exit(2)\n}',
        runnable: false,
        see: ['exit_with_error']
    }),
    b({
        name: 'exit_with_error',
        category: 'Time and process',
        signatures: ['exit_with_error(message)'],
        params: [{ name: 'message', doc: 'Text for standard error, printed as it is.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Prints a message to standard error and exits with status 1.',
        details: 'No traceback and no error kind in front, and `try` does not catch it. For messages meant for the person running the program.',
        returns: 'Does not return.',
        returnType: 'never',
        see: ['exit', 'panic'],
        example: 'if length(args) < 2 {\n    exit_with_error("usage: greet <name>")\n}\nemit "hello, " + args[1]',
        runnable: false
    }),
    b({
        name: 'getpid',
        category: 'Time and process',
        signatures: ['getpid()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'The id of this process.',
        details: 'Handy for temporary file names that do not clash.',
        returns: 'An int.',
        returnType: 'int',
        example: 'emit "running as process " + getpid()'
    }),
    b({
        name: 'executable_path',
        category: 'Time and process',
        signatures: ['executable_path()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'Path of the native executable that is running this program.',
        details: 'For a program run with `omg file.omg` that is `omg` itself; for a built program it is the program.',
        returns: 'A string, or `false` where there is no executable (in the browser).',
        returnType: 'any',
        example: 'alloc exe := executable_path()\nif exe == false {\n    emit "no executable here"\n} else {\n    emit "running " + exe\n}'
    }),
    b({
        name: 'env_get',
        category: 'Time and process',
        signatures: ['env_get(name)'],
        params: [{ name: 'name', doc: 'The environment variable name.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Looks up an environment variable by name.',
        details: 'Returns the variable\'s value as a string, or `none` when no variable with that name is set in the process environment.',
        returns: 'A string, or `none` if the variable is not set.',
        returnType: 'any',
        raises: ['TypeError: `name` is not a string.'],
        example: 'alloc home := env_get("HOME")\nif home != none {\n    emit home\n}',
        runnable: false,
        see: ['executable_path', 'subprocess']
    }),
    b({
        name: 'subprocess',
        category: 'Time and process',
        signatures: ['subprocess(argv)'],
        params: [{ name: 'argv', doc: 'A list of strings: the program, then its arguments.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Runs another program, waits for it, and returns its exit code.',
        details: 'The child shares this program\'s input and output. No shell is involved, so nothing in `argv` is expanded or split.',
        returns: 'The exit code, as an int.',
        returnType: 'int',
        raises: ['ProcessError: the program cannot be started: `.NotFound`, `.Denied`, `.WrongKind` for a file that is no program.'],
        example: 'alloc code := subprocess(["git", "status", "--short"])\nif code != 0 {\n    emit "git failed"\n}',
        runnable: false,
        see: ['process_start']
    }),
    b({
        name: 'user_ids',
        category: 'Time and process',
        signatures: ['user_ids()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'Who this program runs as.',
        details: 'The numbers that count when the program opens something (the effective ones).',
        returns: 'A dict: `uid`, `gid`, and in `groups` a list of the other groups.',
        returnType: 'dict',
        raises: ['SystemError.Unsupported: users have no numbers on Windows.'],
        see: ['process_start', 'file_set_owner', 'file_info'],
        example: 'emit user_ids().uid == 0       # is this root?',
        runnable: false
    }),
    b({
        name: 'process_start',
        category: 'Time and process',
        signatures: ['process_start(argv, options)'],
        params: [
            { name: 'argv', doc: 'A list of strings: the program, then its arguments.' },
            { name: 'options', doc: 'A dict: `stdin`, `stdout`, `stderr`, `dir`, `env`, `group`, `foreground`, `session`, `ignore`, `user`, `fds` and `pty`, all optional.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Starts another program, with streams of its own, and goes on.',
        details: 'A stream is `"pipe"`, `"null"`, `"<path"`, `">path"`, `">>path"`, a handle, or for `stderr` `"stdout"`; one that is left out is shared with this program. `env` holds changes to the environment, where `none` takes a name away. With `group: true` it is in a process group of its own, which Ctrl-C does not reach, with a number in that group; `foreground: true` also gives its group the terminal. With `session: true` it is in a session of its own that has no terminal (not on Windows). `ignore` names signals that it does not hear. `fds` gives it more descriptors: numbers from 3 on, as strings, and their handles, or `none` to close one. `user: {uid, gid, groups}` runs it as somebody else, which only root may (not on Windows). `pty: true`, or `pty: [rows, columns]`, gives it a terminal of its own instead of streams (not on Windows). Read, write and wait for the pipes with `tcp_read`, `tcp_write` and `tcp_poll`, and close them with `tcp_close`. To run a program and have what it prints, `std/process` is easier.',
        returns: 'A dict: `process` (for `process_wait` and `process_stop`), `pid`, and in `stdin`, `stdout` and `stderr` the handles of the pipes, or `none`. With the option `pty` also `pty`, for `pty_read` and the others.',
        returnType: 'dict',
        raises: [
            'ProcessError: the program cannot be started: `.NotFound`, `.Denied`, `.WrongKind` for a file that is no program.',
            'FileError: the folder or a file that the options name cannot be used.',
            'ValueError: an option means nothing.'
        ],
        example: 'alloc p := process_start(["sort"], {stdin: "pipe", stdout: "pipe"})\ntcp_write(p.stdin, "b\\na\\n")\ntcp_close(p.stdin)\nemit bytes_to_string(tcp_read(p.stdout, 100))\ntcp_close(p.stdout)\nprocess_wait(p.process, -1)',
        runnable: false,
        see: ['process_wait', 'process_event', 'process_stop', 'tcp_poll', 'subprocess']
    }),
    b({
        name: 'process_exec',
        category: 'Time and process',
        signatures: ['process_exec(argv, options)'],
        params: [
            { name: 'argv', doc: 'The program and its arguments, as strings.' },
            { name: 'options', doc: 'As for `process_start`, but no `"pipe"` and no `pty`. All can be left out.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'This program becomes another one, in the same process.',
        details: 'It keeps its number, and whoever waits for it gets the exit code of the other program. On Windows this program stays, waits for the other one, and ends with its exit code.',
        returns: 'Nothing: it returns only by an error, and then nothing has changed.',
        raises: [
            'ProcessError: the program cannot be started: `.NotFound`, `.Denied`, `.WrongKind` for a file that is no program.',
            'FileError: the folder or a file that the options name cannot be used.',
            'ValueError: an option means nothing.'
        ],
        example: 'process_exec(["sort", "names.txt"], {stdout: ">sorted.txt"})',
        runnable: false,
        see: ['process_start', 'subprocess']
    }),
    b({
        name: 'process_nice',
        category: 'Time and process',
        signatures: ['process_nice(pid)', 'process_nice(pid, nice)'],
        params: [
            { name: 'pid', doc: 'The number of a process; 0 is this one, and `-g` the process group g.' },
            { name: 'nice', doc: 'From -20 (it goes first) to 19 (it lets all others go first). Only root may lower it.' }
        ],
        minArgs: 1, maxArgs: 2,
        summary: 'Tells or changes how much a process gives way to others.',
        details: 'Not on Windows.',
        returns: 'What it was.',
        returnType: 'int',
        raises: ['ProcessError: there is no such process (`.NotFound`), or this user may not do that (`.Denied`).'],
        example: 'process_nice(0, 10)',
        runnable: false,
        see: ['process_start', 'process_limit']
    }),
    b({
        name: 'process_limit',
        category: 'Time and process',
        signatures: ['process_limit(name)', 'process_limit(name, now, most)'],
        params: [
            { name: 'name', doc: '`"cpu_time"` in seconds, `"file_size"`, `"data"`, `"stack"`, `"core"`, `"memory"` in bytes, `"open_files"`, `"processes"` and others.' },
            { name: 'now', doc: 'The limit from now on, or `none` for no limit.' },
            { name: 'most', doc: 'As far as it can be raised again. Only root may raise this one.' }
        ],
        minArgs: 1, maxArgs: 3,
        summary: 'Tells or changes how much this program, and those that it starts, may have of something.',
        details: 'Not on Windows.',
        returns: 'What it was: `[now, most]`, with `none` where there is no limit.',
        returnType: 'list',
        raises: [
            'ValueError: there is no such limit, it is negative, or the limit now is above the most.',
            'ProcessError.Denied: only root can raise the most.'
        ],
        example: 'emit process_limit("open_files")   # → [1024, 524288]',
        runnable: false,
        see: ['process_nice', 'process_start', 'process_confine']
    }),
    b({
        name: 'process_confine',
        category: 'Time and process',
        signatures: ['process_confine()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'From now on this program can use what it has open, and nothing else: for one that reads what strangers have made.',
        details: 'Reading and writing files, pipes and sockets that are open goes on, and so do memory, clocks, `sleep_ms`, `random_bytes` and ending. Opening files, asking about paths, connections, names of computers, UDP to an address, starting programs, `fork` and signals to others are errors (`Denied`). Nothing takes that back. Linux and OMG OS; on macOS the system has a similar set of rules. Not on Windows, and not in JavaScript.',
        returns: '`none`.',
        returnType: 'none',
        raises: [
            'ProcessError: this system cannot do that (`.Unsupported`), and nothing was given up.',
            'ValueError: the terminal is in raw mode.'
        ],
        example: 'process_confine()',
        runnable: false,
        see: ['process_limit', 'fork', 'tcp_pair']
    }),
    b({
        name: 'process_wait',
        category: 'Time and process',
        signatures: ['process_wait(process, timeout_ms)'],
        params: [
            { name: 'process', doc: 'The `process` that `process_start` returned.' },
            { name: 'timeout_ms', doc: 'How long to wait. Negative waits without limit; 0 only looks.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Waits for a program to end.',
        details: 'The exit code is given once. A program that a signal ended has 128 and the number of the signal.',
        returns: 'The exit code, as an int, or `none` when the time was up first.',
        returnType: 'any',
        raises: ['ValueError: there is no such process, or its exit code was already given.'],
        example: 'if process_wait(p.process, 5000) == none {\n    process_stop(p.process, true)\n    process_wait(p.process, -1)\n}',
        runnable: false,
        see: ['process_start', 'process_stop']
    }),
    b({
        name: 'process_stop',
        category: 'Time and process',
        signatures: ['process_stop(process, force)'],
        params: [
            { name: 'process', doc: 'The `process` that `process_start` returned.' },
            { name: 'force', doc: '`false` asks it to end (SIGTERM), `true` ends it (SIGKILL). On Windows both end it at once.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Asks a program to end, or ends it.',
        details: 'It still has to be waited for, with `process_wait`.',
        returns: 'Nothing.',
        raises: ['ValueError: there is no such process, or its exit code was already given.'],
        example: 'process_stop(p.process, false)\nemit process_wait(p.process, 2000)',
        runnable: false,
        see: ['process_start', 'process_wait']
    }),
    b({
        name: 'process_kill',
        category: 'Time and process',
        signatures: ['process_kill(pid, force)'],
        params: [
            { name: 'pid', doc: 'The number of a process, as `getpid()` gives it, or `-g` for every process of the group `g` (not on Windows).' },
            { name: 'force', doc: '`false` asks it to end (SIGTERM), `true` ends it (SIGKILL). On Windows both end it at once.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Asks any process to end, or ends it.',
        details: 'For a program that this one started, use `process_stop`.',
        returns: '`true`, or `false` when there is no such process.',
        returnType: 'bool',
        raises: [
            'ProcessError.Denied: the process belongs to somebody else.',
            'ValueError: `pid` is 0 or -1.'
        ],
        example: 'if process_kill(4711, false) == false {\n    emit "it has ended already"\n}',
        runnable: false,
        see: ['process_stop', 'process_signal', 'getpid']
    }),
    b({
        name: 'process_event',
        category: 'Time and process',
        signatures: ['process_event(process, timeout_ms)'],
        params: [
            { name: 'process', doc: 'The `process` that `process_start` returned.' },
            { name: 'timeout_ms', doc: 'How long to wait. Negative waits without limit; 0 only looks.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Waits until a program ends, stops or goes on.',
        details: 'After `"ended"` and `"killed"` the process is gone, as after `process_wait`. Windows only knows `"ended"`. Of a stop and a going on that follow each other before anybody asks, only the last is told.',
        returns: 'A dict: `what` (`"ended"`, `"killed"`, `"stopped"` or `"continued"`), `code` (what `process_wait` gives, `none` while the program is still there) and `signal` (its name, or `none`). `none` when the time was up first.',
        returnType: 'any',
        raises: ['ValueError: there is no such process, or its end was already told.'],
        example: 'alloc e := process_event(p.process, -1)\nif e.what == "stopped" { emit "stopped by " + e.signal }',
        runnable: false,
        see: ['process_wait', 'process_signal', 'terminal_group']
    }),
    b({
        name: 'process_signal',
        category: 'Time and process',
        signatures: ['process_signal(pid, name)'],
        params: [
            { name: 'pid', doc: 'The number of a process, or `-g` for every process of the group `g`.' },
            { name: 'name', doc: 'The signal without `SIG`, such as `"STOP"`, `"CONT"` or `"HUP"`; `"0"` only looks whether the process is there.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Sends a signal to a process.',
        details: 'Windows only knows `"KILL"`, `"TERM"` and `"0"`.',
        returns: '`true`, or `false` when there is no such process.',
        returnType: 'bool',
        raises: [
            'ValueError: there is no such signal, or `pid` is 0 or -1.',
            'ProcessError.Denied: the process belongs to somebody else.'
        ],
        example: 'process_signal(p.pid, "STOP")\nprocess_signal(p.pid, "CONT")',
        runnable: false,
        see: ['process_event', 'process_kill', 'signal_action']
    }),
    b({
        name: 'signal_action',
        category: 'Time and process',
        signatures: ['signal_action(name)', 'signal_action(name, how)'],
        params: [
            { name: 'name', doc: 'The signal without `SIG`, such as `"HUP"`.' },
            { name: 'how', doc: '`"default"`, `"ignore"`, or `"count"`: then it has no other effect, and `signals_seen` tells of it. Left out, nothing changes.' }
        ],
        minArgs: 1, maxArgs: 2,
        summary: 'What happens in this program when a signal comes.',
        details: 'Programs that are started hear all signals as usual, whatever this one does with them. KILL, STOP and the signals of a fault cannot be changed.',
        returns: 'What it was: `"default"`, `"ignore"` or `"count"`.',
        returnType: 'string',
        raises: [
            'ValueError: there is no such signal, or it cannot be changed.',
            'ProcessError.Unsupported: on Windows none can.'
        ],
        example: 'signal_action("HUP", "ignore")',
        runnable: false,
        see: ['signals_seen', 'interrupted', 'process_signal']
    }),
    b({
        name: 'signals_seen',
        category: 'Time and process',
        signatures: ['signals_seen()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'The counted signals that came since the last call.',
        details: 'Those that `signal_action(name, "count")` or `interrupted()` asked for. A `tcp_poll` that is waiting ends when one comes.',
        returns: 'A list of their names, each once.',
        returnType: 'list',
        example: 'signal_action("CHLD", "count")\ntcp_poll([], [], 1000)\nif "CHLD" in signals_seen() { emit "a program has ended or stopped" }',
        runnable: false,
        see: ['signal_action', 'interrupted', 'tcp_poll']
    }),
    b({
        name: 'terminal_group',
        category: 'Time and process',
        signatures: ['terminal_group()', 'terminal_group(group)'],
        params: [
            { name: 'group', doc: 'The process group that is to have the terminal; 0 for the one of this program. Left out, nothing changes.' }
        ],
        minArgs: 0, maxArgs: 1,
        summary: 'Which process group has the terminal.',
        details: 'That group can read what is typed, and Ctrl-C and Ctrl-Z go to it. To start a program in front, give `process_start` the option `foreground`.',
        returns: 'The group that has it, or had it before; `none` without a terminal, and on Windows.',
        returnType: 'any',
        raises: ['SystemError: there is no such process group in this terminal.'],
        example: 'terminal_group(0)       # after a program in front has stopped or ended',
        runnable: false,
        see: ['process_start', 'process_event', 'signal_action']
    }),
    b({
        name: 'co_make',
        category: 'Coroutines',
        signatures: ['co_make(work)', 'co_make(work, owner)'],
        params: [
            { name: 'work', doc: 'A proc without parameters.' },
            { name: 'owner', doc: 'With one it is a task: co_wait() inside stands still for whoever runs the task.' }
        ],
        minArgs: 1, maxArgs: 2,
        summary: 'Makes a coroutine: a proc that can stand still in the middle and go on later.',
        details: NOT_PROMISED,
        returns: 'The coroutine, which has not begun yet.',
        returnType: 'proc',
        raises: ['TypeError: `work` is no proc or has parameters.'],
        example: 'alloc c := co_make(proc() { co_rest(1) return 2 })\nemit co_run(c)   # → true\nemit co_value(c) # → 1',
        see: ['co_run', 'co_value']
    }),
    b({
        name: 'co_run',
        category: 'Coroutines',
        signatures: ['co_run(c)', 'co_run(c, value)'],
        params: [
            { name: 'c', doc: 'What co_make() gave.' },
            { name: 'value', doc: 'What co_rest() or co_wait() gives in there, none without it.' }
        ],
        minArgs: 1, maxArgs: 2,
        summary: 'Lets a coroutine go on until it stands still or has ended.',
        details: NOT_PROMISED,
        returns: 'true when it stands still, false when it has ended.',
        returnType: 'bool',
        raises: ['ValueError: it has ended already. RuntimeError: it runs.'],
        example: 'alloc c := co_make(proc() { return 2 })\nemit co_run(c)   # → false\nemit co_value(c) # → 2',
        see: ['co_make', 'co_fail']
    }),
    b({
        name: 'co_fail',
        category: 'Coroutines',
        signatures: ['co_fail(c, text)'],
        params: [
            { name: 'c', doc: 'What co_make() gave.' },
            { name: 'text', doc: 'The error, such as `"CancelledError: enough"`.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Lets a coroutine go on with an error that is raised where it stands.',
        details: NOT_PROMISED,
        returns: 'true when it stands still again, false when it has ended.',
        returnType: 'bool',
        raises: ['ValueError: it has ended already. RuntimeError: it runs.'],
        example: 'alloc c := co_make(proc() { try { co_rest(1) } finally { emit "tidied up" } })\nco_run(c)\nemit co_fail(c, "OwnError: stop") # → false',
        see: ['co_run']
    }),
    b({
        name: 'co_value',
        category: 'Coroutines',
        signatures: ['co_value(c)'],
        params: [
            { name: 'c', doc: 'What co_make() gave.' }
        ],
        minArgs: 1, maxArgs: 1,
        summary: 'What a coroutine handed out when it stood still, or what its proc returned.',
        details: NOT_PROMISED,
        returns: 'That value.',
        returnType: 'any',
        raises: ['The error that ended it, each time. RuntimeError: it runs.'],
        example: 'alloc c := co_make(proc() { co_rest("half") return "whole" })\nco_run(c)\nemit co_value(c) # → half',
        see: ['co_run', 'co_rest']
    }),
    b({
        name: 'co_rest',
        category: 'Coroutines',
        signatures: ['co_rest(value)'],
        params: [
            { name: 'value', doc: 'What co_value() gives meanwhile.' }
        ],
        minArgs: 1, maxArgs: 1,
        summary: 'Stands still, for whoever runs this coroutine.',
        details: NOT_PROMISED,
        returns: 'The value of the next co_run().',
        returnType: 'any',
        raises: ['RuntimeError: not in a coroutine, or in a proc that C or the runtime has called.'],
        example: 'alloc c := co_make(proc() { emit co_rest(1) })\nco_run(c)\nco_run(c, "again") # → again',
        see: ['co_run']
    }),
    b({
        name: 'co_wait',
        category: 'Coroutines',
        signatures: ['co_wait(value)'],
        params: [
            { name: 'value', doc: 'What co_value() of the task gives meanwhile.' }
        ],
        minArgs: 1, maxArgs: 1,
        summary: 'The task stands still, with all coroutines that it runs.',
        details: NOT_PROMISED,
        returns: 'The value of the next co_run() of the task.',
        returnType: 'any',
        raises: ['RuntimeError: not in a task, or in a proc that C or the runtime has called.'],
        example: 'alloc t := co_make(proc() { emit co_wait(1) }, "owner")\nco_run(t)\nco_run(t, "again") # → again',
        see: ['co_make', 'co_rest']
    }),
    b({
        name: 'fork',
        category: 'Time and process',
        signatures: ['fork()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'Splits the process in two (POSIX `fork`).',
        details: 'Finished children are cleaned up on their own; there is no `wait`.',
        returns: '0 in the child; the child\'s process id in the parent.',
        returnType: 'int',
        raises: ['ProcessError: `.Limit` when there are too many processes, `.Unsupported` on Windows.'],
        platform: 'Not on Windows, where it raises ProcessError.Unsupported.',
        example: 'alloc pid := fork()\nif pid == 0 {\n    emit "in the child"\n    exit(0)\n}\nemit "started child " + pid',
        runnable: false
    }),
    b({
        name: 'interrupted',
        category: 'Time and process',
        signatures: ['interrupted()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'How many times the program has been asked to stop (Ctrl-C, SIGTERM).',
        details: 'The first call takes those requests over: from then on they no longer end the program, they are counted here for it to act on. A server uses it to finish what it is doing and close down cleanly.',
        returns: 'An int.',
        returnType: 'int',
        example: 'loop interrupted() == 0 {\n    sleep_ms(100)\n}\nemit "shutting down"',
        runnable: false,
        see: ['tcp_poll']
    }),
    b({
        name: 'random_bytes',
        category: 'Time and process',
        signatures: ['random_bytes(count)'],
        params: [{ name: 'count', doc: 'How many bytes, from 0 to 1048576.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Bytes nobody can guess, from the system.',
        details: 'They come from the operating system\'s own source of randomness, the one keys and passwords are made from. For a number in a range, put bytes together and take the remainder.',
        returns: 'A byte list of `count` bytes.',
        example: 'alloc b := random_bytes(4)\nemit (b[0] << 24 | b[1] << 16 | b[2] << 8 | b[3]) % 6 + 1',
        runnable: true,
        see: ['time_ms']
    }),

    // --- Pseudo-terminals ---------------------------------------------------
    b({
        name: 'pty_spawn',
        category: 'Pseudo-terminals',
        signatures: ['pty_spawn(argv)'],
        params: [{ name: 'argv', doc: 'A list of strings: the program, then its arguments.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Starts a program inside a pseudo-terminal and returns a handle to it.',
        details: 'The program believes it is talking to a terminal. Read what it prints with `pty_read`, type into it with `pty_write`; `tcp_poll` waits for it together with other handles. `process_start` with the option `pty` does the same with a directory, an environment and a size.',
        returns: 'An int handle.',
        returnType: 'int',
        raises: ['ProcessError: the program cannot be started.'],
        platform: 'Not on Windows, where it raises ProcessError.Unsupported.',
        see: ['pty_read', 'pty_write', 'pty_close', 'pty_resize'],
        example: 'alloc sh := pty_spawn(["/bin/sh"])\npty_write(sh, "echo hi\\n")\nsleep_ms(100)\nprint(pty_read(sh))\npty_close(sh)',
        runnable: false
    }),
    b({
        name: 'pty_read',
        category: 'Pseudo-terminals',
        signatures: ['pty_read(handle)'],
        params: [{ name: 'handle', doc: 'A handle from `pty_spawn`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'What the program has written since the last read. It never waits.',
        returns: 'A string (`""` when there is nothing new), or `false` once the program has gone.',
        returnType: 'any',
        see: ['pty_spawn'],
        example: 'alloc out := pty_read(sh)\nif out == false {\n    emit "the program has exited"\n} elif out != "" {\n    print(out)\n}',
        runnable: false
    }),
    b({
        name: 'pty_write',
        category: 'Pseudo-terminals',
        signatures: ['pty_write(handle, text)'],
        params: [
            { name: 'handle', doc: 'A handle from `pty_spawn`.' },
            { name: 'text', doc: 'What to type into the program.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Sends text to the program, as if it had been typed.',
        see: ['pty_spawn'],
        returns: 'The number of bytes that were taken; 0 when the program takes no more for now.',
        example: 'pty_write(sh, "ls -la\\n")',
        runnable: false
    }),
    b({
        name: 'pty_close',
        category: 'Pseudo-terminals',
        signatures: ['pty_close(handle)'],
        params: [{ name: 'handle', doc: 'A handle from `pty_spawn`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Closes a pseudo-terminal.',
        see: ['pty_spawn'],
        returns: 'Nothing.',
        example: 'pty_write(sh, "exit\\n")\npty_close(sh)',
        runnable: false
    }),
    b({
        name: 'pty_resize',
        category: 'Pseudo-terminals',
        signatures: ['pty_resize(terminal, rows, cols)'],
        params: [
            { name: 'terminal', doc: 'A handle from `pty_spawn`, 0, 1 or 2 for the terminal behind that stream, or the path of one.' },
            { name: 'rows', doc: 'Height in character rows.' },
            { name: 'cols', doc: 'Width in character columns.' }
        ],
        minArgs: 3, maxArgs: 3,
        summary: 'Gives a terminal a new size, which its programs are told.',
        see: ['pty_spawn'],
        returns: 'Nothing.',
        example: '# 40 rows of 120 columns\npty_resize(sh, 40, 120)',
        runnable: false
    }),

    // --- Networking ---------------------------------------------------------
    b({
        name: 'tcp_listen',
        category: 'Networking',
        signatures: ['tcp_listen(host, port)'],
        params: [
            { name: 'host', doc: 'The address to listen on: `"127.0.0.1"` for this machine only, `"0.0.0.0"` for everyone, `"::"` for everyone over IPv6 as well, `"unix:<path>"` for a socket that is a file on this machine.' },
            { name: 'port', doc: 'The port number.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Opens a listening TCP socket.',
        returns: 'An int handle, to pass to `tcp_accept`.',
        returnType: 'int',
        raises: ['NetError: the address cannot be used: taken (`.Busy`), not allowed (`.Denied`), not of this machine (`.Unreachable`).'],
        example: 'alloc server := tcp_listen("127.0.0.1", 8080)\nloop true {\n    alloc conn := tcp_accept(server)\n    tcp_write(conn, "hello\\n")\n    tcp_close(conn)\n}',
        runnable: false,
        see: ['tcp_accept', 'tcp_poll']
    }),
    b({
        name: 'tcp_accept',
        category: 'Networking',
        signatures: ['tcp_accept(listener)'],
        params: [{ name: 'listener', doc: 'A handle from `tcp_listen`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Takes the next incoming connection, waiting for one if need be.',
        returns: 'An int handle for the connection. `false` when the listener is non-blocking and nobody is waiting.',
        returnType: 'any',
        see: ['tcp_listen', 'tcp_nonblocking'],
        example: 'alloc server := tcp_listen("127.0.0.1", 8080)\nalloc conn := tcp_accept(server)\nemit "connection from " + tcp_peer(conn)\ntcp_close(conn)',
        runnable: false
    }),
    b({
        name: 'tcp_connect',
        category: 'Networking',
        signatures: ['tcp_connect(host, port)', 'tcp_connect(host, port, ms)'],
        params: [
            { name: 'host', doc: 'A name, or an address such as `"127.0.0.1"` or `"::1"`. All addresses that a name has are tried.' },
            { name: 'port', doc: 'The port number.' },
            { name: 'ms', doc: 'How long to wait for an answer at most, in milliseconds. Without it that can take minutes.' }
        ],
        minArgs: 2, maxArgs: 3,
        summary: 'Opens a TCP connection to another machine or program.',
        returns: 'An int handle.',
        returnType: 'int',
        raises: ['NetError: there is no such host (`.NotFound`), nobody listens there (`.Refused`), no way leads there (`.Unreachable`), or it took too long (`.Timeout`).'],
        see: ['tcp_read', 'tcp_write'],
        example: 'alloc conn := tcp_connect("127.0.0.1", 8080)\ntcp_write(conn, "GET / HTTP/1.0\\r\\n\\r\\n")\nemit bytes_to_string(tcp_read(conn, 4096))\ntcp_close(conn)',
        runnable: false
    }),
    b({
        name: 'tcp_pair',
        category: 'Networking',
        signatures: ['tcp_pair()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'Two sockets that are connected with each other: what is written to one is read from the other.',
        details: 'For a program that calls `fork()`: both programs then have both, and each closes one.',
        returns: 'A list of two int handles.',
        returnType: 'list',
        raises: ['NetError.Unsupported: there are none on Windows in a program built through C.'],
        example: 'alloc pair := tcp_pair()\ntcp_write(pair[0], "hi")\nemit bytes_to_string(tcp_read(pair[1], 10))',
        see: ['fork', 'tcp_read', 'tcp_write', 'tcp_close'],
        runnable: false
    }),
    b({
        name: 'tcp_read',
        category: 'Networking',
        signatures: ['tcp_read(handle, max)'],
        params: [
            { name: 'handle', doc: 'A connection handle.' },
            { name: 'max', doc: 'Read at most this many bytes.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Reads up to `max` bytes from a connection.',
        details: 'Three different results to tell apart: a byte list with what arrived; an empty one once the other side has closed; `false` when the socket is non-blocking and nothing has arrived yet. Compare with `== false` to separate the last two.',
        returns: 'A byte list, or `false`.',
        returnType: 'any',
        raises: [
            'NetError.Closed: the other end broke the connection off.',
            'ValueError: the handle is not an open connection.'
        ],
        example: 'alloc data := tcp_read(conn, 4096)\nif data == false {\n    # nothing yet\n} elif length(data) == 0 {\n    tcp_close(conn)\n} else {\n    emit bytes_to_string(data)\n}',
        runnable: false,
        see: ['tcp_write', 'tcp_nonblocking']
    }),
    b({
        name: 'tcp_write',
        category: 'Networking',
        signatures: ['tcp_write(handle, data)', 'tcp_write(handle, data, offset)'],
        params: [
            { name: 'handle', doc: 'A connection handle.' },
            { name: 'data', doc: 'A string, a byte list or a list of bytes.' },
            { name: 'offset', doc: 'Start this many bytes into `data`: for carrying on after a partial write.' }
        ],
        minArgs: 2, maxArgs: 3,
        summary: 'Sends a string or bytes over a connection.',
        details: 'On a non-blocking socket it sends what fits; use the return value as the next `offset`.',
        returns: 'The number of bytes sent.',
        returnType: 'int',
        raises: [
            'NetError.Closed: nobody is at the other end any more.',
            'ValueError: the handle is not an open connection.'
        ],
        see: ['tcp_read', 'tcp_nonblocking'],
        example: 'alloc sent := tcp_write(conn, "hello\\n")\nemit sent + " bytes sent"',
        runnable: false
    }),
    b({
        name: 'tcp_close',
        category: 'Networking',
        signatures: ['tcp_close(handle)'],
        params: [{ name: 'handle', doc: 'A listener or connection handle.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Closes a socket.',
        returnType: 'none',
        returns: 'Nothing.',
        example: 'tcp_write(conn, "bye\\n")\ntcp_close(conn)',
        runnable: false
    }),
    b({
        name: 'tcp_peer',
        category: 'Networking',
        signatures: ['tcp_peer(handle)'],
        params: [{ name: 'handle', doc: 'A connection handle.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Who is at the other end of a connection.',
        returns: 'A string such as `"203.0.113.9:53012"`.',
        returnType: 'string',
        raises: ['ValueError: the handle is not an open connection.'],
        example: 'alloc conn := tcp_accept(server)\nemit "connection from " + tcp_peer(conn)',
        runnable: false
    }),
    b({
        name: 'tcp_local',
        category: 'Networking',
        signatures: ['tcp_local(handle)'],
        params: [{ name: 'handle', doc: 'The handle of a connection or a listening socket.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'The address and the port of this end.',
        returns: 'A string such as `"127.0.0.1:40123"`, `"[0:0:0:0:0:0:0:1]:40123"` or `"unix"`.',
        returnType: 'string',
        raises: ['ValueError: the handle is not an open socket.'],
        example: 'alloc server := tcp_listen("127.0.0.1", 0)      # the system chooses a port\nemit "listening at " + tcp_local(server)',
        runnable: false
    }),
    b({
        name: 'udp_open',
        category: 'Networking',
        signatures: ['udp_open(host, port)'],
        params: [
            { name: 'host', doc: 'An address of this machine, `""` for all of IPv4 and `"::"` for all, or the address of a group (multicast) to enter.' },
            { name: 'port', doc: 'The port, 0 for one that the system chooses.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Opens a port for single packets (UDP).',
        details: '`tcp_local`, `tcp_poll` and `tcp_close` take the handle too.',
        returns: 'A handle.',
        returnType: 'int',
        raises: ['NetError: the port is taken (`.Busy`), or this machine has no such address (`.Unreachable`).'],
        example: 'alloc h := udp_open("", 0)\nudp_send(h, "hello", "127.0.0.1", 9999)\ntcp_close(h)',
        runnable: false,
        see: ['udp_send', 'udp_recv', 'tcp_listen']
    }),
    b({
        name: 'udp_send',
        category: 'Networking',
        signatures: ['udp_send(handle, data, host, port)'],
        params: [
            { name: 'handle', doc: 'A handle from `udp_open`.' },
            { name: 'data', doc: 'A string, a byte list or a list of bytes, at most 65,507 of them.' },
            { name: 'host', doc: 'An address or a name.' },
            { name: 'port', doc: 'The port there.' }
        ],
        minArgs: 4, maxArgs: 4,
        summary: 'Sends bytes as one packet.',
        details: 'Nobody says whether it arrives.',
        returns: 'The number of bytes. `false` when the handle does not wait (`tcp_nonblocking`) and the system has no room.',
        returnType: 'any',
        raises: ['NetError: there is no such host (`.NotFound`), no way there (`.Unreachable`), or it is too much for one packet.'],
        example: 'alloc h := udp_open("", 0)\nudp_send(h, "hello", "127.0.0.1", 9999)',
        runnable: false,
        see: ['udp_open', 'udp_recv']
    }),
    b({
        name: 'udp_recv',
        category: 'Networking',
        signatures: ['udp_recv(handle, timeout_ms)'],
        params: [
            { name: 'handle', doc: 'A handle from `udp_open`.' },
            { name: 'timeout_ms', doc: 'How long to wait. Negative waits without limit; 0 only looks.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Waits for the next packet.',
        returns: '`[bytes, host, port]`: what is in it, and who sent it. `none` when none came in that time, or a signal did that the program counts.',
        returnType: 'any',
        raises: ['ValueError: the handle is not from `udp_open`.'],
        example: 'alloc packet := udp_recv(h, 1000)\nif packet != none { emit packet[1] + " says " + bytes_to_string(packet[0]) }',
        runnable: false,
        see: ['udp_open', 'udp_send', 'tcp_poll']
    }),
    b({
        name: 'udp_set',
        category: 'Networking',
        signatures: ['udp_set(handle, changes)'],
        params: [
            { name: 'handle', doc: 'A handle from `udp_open`.' },
            { name: 'changes', doc: 'A dict with any of `hops` (1 to 255), `whole`, `tell_hops` and `errors` (true or false).' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'How packets are sent, and what is told about them.',
        details: '`hops`: how many routers a packet may pass. `whole`: no router may take it apart. `tell_hops`: `udp_recv` gives a fourth item, the hops that were left. `errors`: what became of packets is kept for `udp_error`. The last two are for Linux and OMG OS.',
        returns: '`none`.',
        returnType: 'none',
        raises: [
            'ValueError: the handle is not from `udp_open`, or there is no such setting.',
            'NetError.Unsupported: this system does not have it.'
        ],
        example: 'alloc h := udp_open("", 0)\nudp_set(h, {hops: 3, errors: true})',
        runnable: false,
        see: ['udp_error', 'udp_send', 'udp_recv']
    }),
    b({
        name: 'udp_error',
        category: 'Networking',
        signatures: ['udp_error(handle)'],
        params: [{ name: 'handle', doc: 'A handle from `udp_open`, with `errors` set by `udp_set`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'What became of a packet that was sent.',
        details: 'For Linux and OMG OS.',
        returns: '`none`, or a dict: `error` (the number of the system), `kind` and `code` (of the ICMP message), `info` (the size that fits), `from` (who said it), `host` and `port` (where it was going), `data` (how it began).',
        returnType: 'any',
        raises: [
            'ValueError: the handle is not from `udp_open`.',
            'NetError.Unsupported: this system does not tell.'
        ],
        example: 'alloc said := udp_error(h)\nif said != none { emit said.from + " says " + said.kind }',
        runnable: false,
        see: ['udp_set', 'tcp_poll']
    }),
    b({
        name: 'dns_lookup',
        category: 'Networking',
        signatures: ['dns_lookup(name)'],
        params: [{ name: 'name', doc: 'The name of a machine.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'The addresses that a name has.',
        returns: 'A list of strings, the IPv4 addresses first, at most 8 of each kind.',
        returnType: 'list',
        raises: ['NetError: there is no such name (`.NotFound`), or no name server answers (`.Timeout`).'],
        example: 'emit dns_lookup("localhost")[0]      # 127.0.0.1',
        runnable: false,
        see: ['tcp_connect', 'udp_send']
    }),
    b({
        name: 'tcp_peer_user',
        category: 'Networking',
        signatures: ['tcp_peer_user(handle)'],
        params: [{ name: 'handle', doc: 'A connection handle.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Who is at the other end of a local socket.',
        details: 'As they were when it connected or began to listen. The system says so, not the other program.',
        returns: 'A dict with `pid`, `uid` and `gid`, or `none` for a connection over a network.',
        returnType: 'any',
        raises: [
            'ValueError: the handle is not an open connection.',
            'NetError.Unsupported: the program runs on Windows.'
        ],
        see: ['tcp_peer', 'user_ids'],
        example: 'alloc conn := tcp_accept(server)\nif tcp_peer_user(conn).uid != user_ids().uid { tcp_close(conn) }',
        runnable: false
    }),
    b({
        name: 'tcp_finish',
        category: 'Networking',
        signatures: ['tcp_finish(handle)'],
        params: [{ name: 'handle', doc: 'The handle of a connection.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Nothing more will be written to a connection.',
        details: 'The other side reads the end, and its answer can still be read. Calling it twice does no harm.',
        returns: '`none`.',
        returnType: 'none',
        raises: [
            'ValueError: the handle is not an open connection.',
            'NetError.Closed: the other end is gone.'
        ],
        example: 'alloc conn := tcp_connect("127.0.0.1", 8080)\ntcp_write(conn, "all I have to say")\ntcp_finish(conn)\nemit bytes_to_string(tcp_read(conn, 1000))',
        runnable: false,
        see: ['tcp_close', 'tcp_read']
    }),
    b({
        name: 'tcp_nonblocking',
        category: 'Networking',
        signatures: ['tcp_nonblocking(handle, on)'],
        params: [
            { name: 'handle', doc: 'A listener or connection handle, or a pipe of `process_start`.' },
            { name: 'on', doc: '`true` so that calls on this socket never wait.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Chooses whether calls on a socket wait.',
        details: 'With it on, `tcp_accept` and `tcp_read` return `false` instead of waiting when there is nothing, and `tcp_write` sends what fits and says how much that was. Sockets start out blocking.',
        see: ['tcp_poll'],
        returns: 'Nothing.',
        example: 'alloc server := tcp_listen("127.0.0.1", 8080)\ntcp_nonblocking(server, true)\nalloc conn := tcp_accept(server)\nif conn == false {\n    emit "nobody is waiting"\n}',
        runnable: false
    }),
    b({
        name: 'tcp_poll',
        category: 'Networking',
        signatures: ['tcp_poll(reads, writes, timeout_ms)'],
        params: [
            { name: 'reads', doc: 'Handles to watch for something to read (for a listener: a connection to accept).' },
            { name: 'writes', doc: 'Handles to watch for room to send.' },
            { name: 'timeout_ms', doc: 'How long to wait. Negative waits without limit; 0 only looks.' }
        ],
        minArgs: 3, maxArgs: 3,
        summary: 'Waits until one of several sockets, pipes or files is ready, or the time is up.',
        details: 'A socket in trouble is reported as ready, so that the read or write that follows finds out. It returns early when the program is interrupted (see `interrupted`).',
        returns: '`[readable, writable]`: two lists of the handles that are ready, in the order they were given.',
        returnType: 'list',
        example: 'alloc ready := tcp_poll([server], [], 1000)\nfor h in ready[0] {\n    alloc conn := tcp_accept(h)\n}',
        runnable: false,
        see: ['tcp_nonblocking', 'interrupted']
    }),

    // --- A window -----------------------------------------------------------
    b({
        name: 'window_open',
        category: 'A window',
        signatures: ['window_open(title, width, height)'],
        params: [
            { name: 'title', doc: 'What the title bar says.' },
            { name: 'width', doc: 'Width of the inside of the window, in pixels.' },
            { name: 'height', doc: 'Its height.' }
        ],
        minArgs: 3, maxArgs: 3,
        summary: 'Opens a window to draw pictures in.',
        details: 'A program can have up to 64 windows, and asks each what happened to it with `window_poll`. On Linux the runtime speaks to the X server that `DISPLAY` names; on Windows it asks user32. Nothing is linked in for either. Only in a program run by `omg` or built to machine code: built through C or as JavaScript, it raises `SystemError.Unsupported`; where there is no display, a `SystemError`.',
        returns: 'A handle for the other `window_` builtins.',
        returnType: 'int',
        example: 'alloc win := window_open("hello", 320, 240)\nalloc pixels := list_repeat(255 * 65536, 320 * 240)\nwindow_draw(win, pixels, 320)\nsleep_ms(2000)\nwindow_close(win)',
        runnable: false,
        see: ['window_draw', 'window_poll', 'window_close']
    }),
    b({
        name: 'window_draw',
        category: 'A window',
        signatures: ['window_draw(window, pixels, width)'],
        params: [
            { name: 'window', doc: 'A handle from `window_open`.' },
            { name: 'pixels', doc: 'A list with one int per pixel, `red * 65536 + green * 256 + blue`, row after row from the top. Or a byte list with four bytes per pixel: blue, green, red and one that means nothing.' },
            { name: 'width', doc: 'How many pixels make a row. The height follows from the length of the list.' }
        ],
        minArgs: 3, maxArgs: 3,
        summary: 'Shows a picture in the window.',
        details: 'The picture does not have to be the size of the window: it is scaled to fit, keeping its shape, with black bars where the shapes differ. The window keeps the picture and repaints it by itself when it has been covered.',
        returns: 'Nothing.',
        example: 'alloc win := window_open("stripes", 256, 100)\nalloc pixels := []\nalloc y := 0\nloop y < 100 {\n    alloc x := 0\n    loop x < 256 {\n        append(pixels, x * 65536 + (255 - x))\n        x := x + 1\n    }\n    y := y + 1\n}\nwindow_draw(win, pixels, 256)',
        runnable: false,
        see: ['window_open', 'window_poll']
    }),
    b({
        name: 'window_poll',
        category: 'A window',
        signatures: ['window_poll(window)'],
        params: [{ name: 'window', doc: 'A handle from `window_open`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'The next thing that happened to the window, without waiting.',
        details: 'Call it until it returns `false`, every few milliseconds: it is also what keeps the window alive. Keys are named by their character (`"a"`, `"A"`, `"."`), or `"space"`, `"enter"`, `"escape"`, `"tab"`, `"backspace"`, `"insert"`, `"delete"`, `"left"`, `"right"`, `"up"`, `"down"`, `"home"`, `"end"`, `"pageup"`, `"pagedown"`, `"f1"` to `"f12"`.',
        returns: '`false` when nothing happened, or a list: `["key", name, held]` / `["keyup", name, held]` (`held` adds up 1 for Shift, 2 for Ctrl, 4 for Alt), `["move", x, y, held]`, `["down", x, y, button, held]` and `["up", x, y, button, held]` (button 1 left, 2 middle, 3 right), `["wheel", x, y, turn, held]` (1 a notch away from the user, -1 towards), `["resize", width, height]`, or `["close"]` when the user closed the window.',
        example: 'alloc win := window_open("press q", 200, 100)\nalloc open := true\nloop open {\n    alloc ev := window_poll(win)\n    loop ev != false {\n        if ev[0] == "close" or (ev[0] == "key" and ev[1] == "q") {\n            open := false\n        }\n        ev := window_poll(win)\n    }\n    sleep_ms(10)\n}\nwindow_close(win)',
        runnable: false,
        see: ['window_open', 'window_draw']
    }),
    b({
        name: 'window_title',
        category: 'A window',
        signatures: ['window_title(window, title)'],
        params: [
            { name: 'window', doc: 'A handle from `window_open`.' },
            { name: 'title', doc: 'The new title.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Gives the window a new title.',
        details: 'The title is what the system shows in the window\'s frame and in its list of windows.',
        returns: 'Nothing.',
        example: 'alloc win := window_open("one", 200, 100)\nwindow_title(win, "two")',
        runnable: false,
        see: ['window_open']
    }),
    b({
        name: 'window_cursor',
        category: 'A window',
        signatures: ['window_cursor(window, shape)'],
        params: [
            { name: 'window', doc: 'A handle from `window_open`.' },
            { name: 'shape', doc: '`"arrow"`, `"hand"`, `"text"`, `"wait"`, `"move"`, `"size-h"`, `"size-v"`, `"size-down"` or `"size-up"`.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Sets the shape of the pointer over the window.',
        details: 'The arrow is the usual pointer, the hand the one shown over something to click, and `"text"` the bar shown over text. `"size-h"` and `"size-v"` are for an edge that is dragged left and right or up and down, `"size-down"` and `"size-up"` for a corner, along `\\` and `/`. Any other shape is a `ValueError`.',
        returns: 'Nothing.',
        example: 'alloc win := window_open("point at me", 200, 100)\nwindow_cursor(win, "hand")',
        runnable: false,
        see: ['window_open', 'window_poll']
    }),
    b({
        name: 'clipboard_get',
        category: 'A window',
        signatures: ['clipboard_get(window)'],
        params: [{ name: 'window', doc: 'A handle from `window_open`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'The text on the system\'s clipboard.',
        details: 'What another program, or this one, last copied. A clipboard that holds something other than text gives `""`.',
        returns: 'A string, `""` when there is no text.',
        example: 'alloc win := window_open("paste", 200, 100)\nemit clipboard_get(win)',
        runnable: false,
        see: ['clipboard_set']
    }),
    b({
        name: 'clipboard_set',
        category: 'A window',
        signatures: ['clipboard_set(window, text)'],
        params: [
            { name: 'window', doc: 'A handle from `window_open`.' },
            { name: 'text', doc: 'The text to put there.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Puts a text on the system\'s clipboard.',
        details: 'Other programs find it with their paste. On Linux the text stays with this program and is handed over when someone pastes, so it is gone when the window closes unless a clipboard manager kept a copy.',
        returns: 'Nothing.',
        example: 'alloc win := window_open("copy", 200, 100)\nclipboard_set(win, "from OMG")',
        runnable: false,
        see: ['clipboard_get']
    }),
    b({
        name: 'window_close',
        category: 'A window',
        signatures: ['window_close(window)'],
        params: [{ name: 'window', doc: 'A handle from `window_open`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Closes the window.',
        details: 'After it another window can be opened. A window still open when the program ends goes with it.',
        returns: 'Nothing.',
        example: 'alloc win := window_open("gone in a second", 200, 100)\nsleep_ms(1000)\nwindow_close(win)',
        runnable: false,
        see: ['window_open']
    }),

    // --- Sound --------------------------------------------------------------
    b({
        name: 'audio_open',
        category: 'Sound',
        signatures: ['audio_open(rate, channels)'],
        params: [
            { name: 'rate', doc: 'Moments of sound a second, from 4000 to 192000: 44100 and 48000 are the usual ones.' },
            { name: 'channels', doc: '`1`, or `2` for left and right.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Opens the loudspeakers to play sound on.',
        details: 'A program has one stream of sound at a time. On Linux the runtime speaks to the sound server (PulseAudio, or PipeWire, which answers the same way) over its socket; on Windows it asks winmm. Nothing is linked in for either. Only in a program run by `omg` or built to machine code: built through C or as JavaScript, it raises `SystemError.Unsupported`; a `SystemError` when there is nothing to play sound on.',
        returns: 'A handle for the other `audio_` builtins.',
        returnType: 'int',
        example: 'alloc out := audio_open(44100, 1)\n# half a second of a 441 Hz saw wave\nalloc samples := []\nalloc i := 0\nloop i < 22050 {\n    append(samples, (i % 100) * 100 - 5000)\n    i := i + 1\n}\nalloc at := 0\nloop audio_played(out) < 22050 {\n    at := at + audio_write(out, samples, at)\n    sleep_ms(10)\n}\naudio_close(out)',
        runnable: false,
        see: ['audio_write', 'audio_played', 'audio_pause', 'audio_close']
    }),
    b({
        name: 'audio_write',
        category: 'Sound',
        signatures: ['audio_write(audio, samples, from)'],
        params: [
            { name: 'audio', doc: 'A handle from `audio_open`.' },
            { name: 'samples', doc: 'A list of ints from -32768 to 32767 (anything beyond is clipped). With two channels: left, right, left, right.' },
            { name: 'from', doc: 'Where in the list to start.' }
        ],
        minArgs: 3, maxArgs: 3,
        summary: 'Hands sound over to be played, as much as there is room for.',
        details: 'It never waits. About half a second of sound can be waiting to be played; when that is full it takes nothing and returns `0`. So a program keeps a position in its samples, adds what each call returns, and calls again a little later. Sound that was written is played even when no more follows.',
        returns: 'How many samples it took, from `from` on.',
        returnType: 'int',
        example: 'alloc out := audio_open(48000, 2)\nalloc samples := list_repeat(0, 2 * 48000)\nalloc at := 0\nloop at < length(samples) {\n    at := at + audio_write(out, samples, at)\n    sleep_ms(10)\n}',
        runnable: false,
        see: ['audio_open', 'audio_played']
    }),
    b({
        name: 'audio_played',
        category: 'Sound',
        signatures: ['audio_played(audio)'],
        params: [{ name: 'audio', doc: 'A handle from `audio_open`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'How much of the sound has been heard so far.',
        details: 'Counted in moments since `audio_open`: divide by the rate for seconds. It never goes back and never passes what was written. It is the clock to show pictures by: sound devices do not run at exactly the speed the computer\'s clock says.',
        returns: 'The number of moments heard.',
        returnType: 'int',
        example: 'alloc out := audio_open(48000, 2)\nalloc seconds := audio_played(out) / 48000',
        runnable: false,
        see: ['audio_write', 'audio_pause']
    }),
    b({
        name: 'audio_pause',
        category: 'Sound',
        signatures: ['audio_pause(audio, on)'],
        params: [
            { name: 'audio', doc: 'A handle from `audio_open`.' },
            { name: 'on', doc: '`true` to hold the sound, `false` to let it go on.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Holds the sound where it is, or lets it go on.',
        details: 'While held, `audio_played` stands still and what was written stays waiting.',
        returns: 'Nothing.',
        example: 'alloc out := audio_open(48000, 2)\naudio_pause(out, true)\nsleep_ms(1000)\naudio_pause(out, false)',
        runnable: false,
        see: ['audio_played']
    }),
    b({
        name: 'audio_close',
        category: 'Sound',
        signatures: ['audio_close(audio)'],
        params: [{ name: 'audio', doc: 'A handle from `audio_open`.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Stops the sound at once and lets go of the device.',
        details: 'Sound that was written and not yet heard is thrown away: to let it finish, wait until `audio_played` has reached what was written. After it another stream can be opened, which is also how to jump to another place in a piece of music.',
        returns: 'Nothing.',
        example: 'alloc out := audio_open(48000, 2)\naudio_close(out)',
        runnable: false,
        see: ['audio_open']
    }),

    // --- C FFI --------------------------------------------------------------
    b({
        name: 'ffi_open',
        category: 'C FFI',
        signatures: ['ffi_open(path)'],
        params: [{ name: 'path', doc: 'Path or name of the shared library (`.dll` on Windows, `.so` or `.dylib` on Unix).' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Loads a native shared library and returns an integer handle.',
        details: 'On Windows loads a `.dll`; on Unix loads a `.so` or `.dylib` when built with `--target c`. Close the handle with `ffi_close` when done.',
        returns: 'An int handle.',
        returnType: 'int',
        raises: [
            'TypeError: `path` is not a string.',
            'SystemError: the library cannot be loaded; `.Unsupported` where there are none (JavaScript, the VM on Linux).'
        ],
        platform: 'Works on native Windows x64 and on any platform via `--target c`; raises `SystemError.Unsupported` in JavaScript.',
        example: 'alloc lib := ffi_open("kernel32.dll")\nalloc get_pid := ffi_sym(lib, "GetCurrentProcessId")\nemit ffi_call(get_pid, "u32:", [])\nffi_close(lib)',
        runnable: false,
        see: ['ffi_sym', 'ffi_call', 'ffi_close']
    }),
    b({
        name: 'ffi_sym',
        category: 'C FFI',
        signatures: ['ffi_sym(lib, name)'],
        params: [
            { name: 'lib', doc: 'An open library handle returned by `ffi_open`.' },
            { name: 'name', doc: 'The exported C symbol or function name.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Looks up a C symbol or function address in an open shared library.',
        details: 'The returned integer pointer can be invoked with `ffi_call` or inspected with `ffi_read` and `ffi_write`.',
        returns: 'An int pointer address.',
        returnType: 'int',
        raises: [
            'TypeError: `lib` is not an int, or `name` is not a string.',
            'ValueError: the library handle is invalid.',
            'SystemError.NotFound: the library has no such name.'
        ],
        example: 'alloc lib := ffi_open("kernel32.dll")\nalloc get_pid := ffi_sym(lib, "GetCurrentProcessId")\nemit get_pid != 0\nffi_close(lib)',
        runnable: false,
        see: ['ffi_open', 'ffi_call', 'ffi_close']
    }),
    b({
        name: 'ffi_call',
        category: 'C FFI',
        signatures: ['ffi_call(fn_ptr, sig, args)'],
        params: [
            { name: 'fn_ptr', doc: 'A C function pointer address returned by `ffi_sym`.' },
            { name: 'sig', doc: 'Type signature `"<ret>:<t0>,<t1>,..."` with up to 6 argument types (`void`, `i8`..`u64`, `f32`, `f64`, `ptr`, `str`).' },
            { name: 'args', doc: 'A list of argument values matching the types in `sig`.' }
        ],
        minArgs: 3, maxArgs: 3,
        summary: 'Calls a C function pointer with up to 6 typed arguments.',
        details: 'The signature string has the form `"<ret>:<t0>,<t1>,..."` (empty after `:` for zero arguments). Supported types are `void` (return only), signed and unsigned integers `i8`, `u8`, `i16`, `u16`, `i32`, `u32`, `i64`, `u64`, floats `f32` and `f64`, raw pointers `ptr`, and NUL-terminated strings `str`. A `ptr` argument also accepts `none` (NULL) or a byte list (`OmgBytes`) passed zero-copy.',
        returns: 'The return value (`none` for `void`, `int` for integers and `ptr`, `float` for `f32`/`f64`, or `string`/`none` for `str`).',
        returnType: 'any',
        raises: [
            'TypeError: `fn_ptr` is not an int, `sig` is not a string, `args` is not a list, or an argument has the wrong type.',
            'ValueError: `fn_ptr` is 0, `sig` is invalid, or more than 6 arguments are passed.',
            'SystemError.Unsupported: there is no FFI here (JavaScript, the VM on Linux).'
        ],
        example: 'alloc lib := ffi_open("ucrtbase.dll")\nalloc fn_abs := ffi_sym(lib, "abs")\nemit ffi_call(fn_abs, "i32:i32", [-42])\nffi_close(lib)',
        runnable: false,
        see: ['ffi_open', 'ffi_sym', 'ffi_alloc', 'ffi_close']
    }),
    b({
        name: 'ffi_close',
        category: 'C FFI',
        signatures: ['ffi_close(lib)'],
        params: [{ name: 'lib', doc: 'A library handle returned by `ffi_open`, or `0` (no-op).' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Unloads an open native shared library handle.',
        details: 'Passing `0` is a safe no-op. Symbols obtained from the library must not be called after it is closed.',
        returns: 'Nothing (`none`).',
        returnType: 'none',
        raises: [
            'TypeError: `lib` is not an int.',
            'SystemError.Unsupported: there is no FFI here (JavaScript, the VM on Linux).'
        ],
        example: 'alloc lib := ffi_open("kernel32.dll")\nffi_close(lib)',
        runnable: false,
        see: ['ffi_open', 'ffi_sym']
    }),
    b({
        name: 'ffi_alloc',
        category: 'C FFI',
        signatures: ['ffi_alloc(size)'],
        params: [{ name: 'size', doc: 'Number of bytes to allocate (non-negative int).' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Allocates `size` zero-initialized bytes of raw C heap memory and returns its pointer address.',
        details: 'Free the returned pointer with `ffi_free` when no longer needed. Read and write fields inside the buffer with `ffi_read` and `ffi_write`, or pass the pointer to `ffi_call` as `ptr`.',
        returns: 'An int pointer address.',
        returnType: 'int',
        raises: [
            'TypeError: `size` is not an int.',
            'ValueError: `size` is negative, or there is not enough memory.',
            'SystemError.Unsupported: there is no FFI here (JavaScript, the VM on Linux).'
        ],
        example: 'alloc p := ffi_alloc(8)\nemit p != 0                   # → true\nemit ffi_read(p, "i64", 0)    # → 0\nffi_free(p)',
        see: ['ffi_free', 'ffi_read', 'ffi_write', 'ffi_call']
    }),
    b({
        name: 'ffi_free',
        category: 'C FFI',
        signatures: ['ffi_free(ptr)'],
        params: [{ name: 'ptr', doc: 'A pointer returned by `ffi_alloc`, or `0` (no-op).' }],
        minArgs: 1, maxArgs: 1,
        summary: 'Frees raw C heap memory allocated by `ffi_alloc`.',
        details: 'Passing `0` is a safe no-op. Do not read, write, or free a pointer again after freeing it.',
        returns: 'Nothing (`none`).',
        returnType: 'none',
        raises: [
            'TypeError: `ptr` is not an int.',
            'SystemError.Unsupported: there is no FFI here (JavaScript, the VM on Linux).'
        ],
        example: 'alloc p := ffi_alloc(16)\nffi_free(p)\nffi_free(0)\nemit "freed"                  # → freed',
        see: ['ffi_alloc', 'ffi_read', 'ffi_write']
    }),
    b({
        name: 'ffi_read',
        category: 'C FFI',
        signatures: ['ffi_read(ptr, kind, offset)'],
        params: [
            { name: 'ptr', doc: 'Base memory address (non-zero int).' },
            { name: 'kind', doc: 'Scalar type (`"i8"`..`"u64"`, `"ptr"`, `"f32"`, `"f64"`), `"cstr"` for a NUL-terminated string, or a non-negative int `n` to read `n` raw bytes.' },
            { name: 'offset', doc: 'Byte offset added to `ptr`.' }
        ],
        minArgs: 3, maxArgs: 3,
        summary: 'Reads a C scalar, NUL-terminated string, or run of raw bytes from `ptr + offset`.',
        details: 'When `kind` is an integer `n`, returns a byte list of `n` bytes. Scalar kinds `"i8"`, `"u8"`, `"i16"`, `"u16"`, `"i32"`, `"u32"`, `"i64"`, `"u64"`, and `"ptr"` return an int; `"f32"` and `"f64"` return a float; `"cstr"` returns a string.',
        returns: 'An int, float, string, or byte list depending on `kind`.',
        returnType: 'any',
        raises: [
            'TypeError: `ptr` or `offset` is not an int, or `kind` is neither a string nor an int.',
            'ValueError: `ptr` is 0, or `kind` is unknown or negative.',
            'SystemError.Unsupported: there is no FFI here (JavaScript, the VM on Linux).'
        ],
        example: 'alloc p := ffi_alloc(16)\nffi_write(p, "i32", 0, -42)\nffi_write(p, "cstr", 4, "hi")\nemit ffi_read(p, "i32", 0)    # → -42\nemit ffi_read(p, "cstr", 4)   # → hi\nemit ffi_read(p, 2, 4)        # → [104, 105]\nffi_free(p)',
        see: ['ffi_write', 'ffi_alloc', 'ffi_free']
    }),
    b({
        name: 'ffi_write',
        category: 'C FFI',
        signatures: ['ffi_write(ptr, kind, offset, value)'],
        params: [
            { name: 'ptr', doc: 'Base memory address (non-zero int).' },
            { name: 'kind', doc: 'Scalar type (`"i8"`..`"u64"`, `"ptr"`, `"f32"`, `"f64"`), `"cstr"` for a NUL-terminated string, or `"bytes"` for a byte list.' },
            { name: 'offset', doc: 'Byte offset added to `ptr`.' },
            { name: 'value', doc: 'The int, float, string, or byte list to write.' }
        ],
        minArgs: 4, maxArgs: 4,
        summary: 'Writes a C scalar, NUL-terminated string, or byte list into `ptr + offset`.',
        details: 'Writing `"cstr"` copies the string bytes followed by a trailing NUL byte (`0`). Writing `"bytes"` copies the bytes of a byte list without adding a NUL terminator.',
        returns: 'Nothing (`none`).',
        returnType: 'none',
        raises: [
            'TypeError: `ptr` or `offset` is not an int, `kind` is not a string, or `value` does not match `kind`.',
            'ValueError: `ptr` is 0, or `kind` is unknown.',
            'SystemError.Unsupported: there is no FFI here (JavaScript, the VM on Linux).'
        ],
        example: 'alloc p := ffi_alloc(16)\nffi_write(p, "u16", 0, 1000)\nffi_write(p, "bytes", 4, to_bytes([65, 66, 0]))\nemit ffi_read(p, "u16", 0)    # → 1000\nemit ffi_read(p, "cstr", 4)   # → AB\nffi_free(p)',
        see: ['ffi_read', 'ffi_alloc', 'ffi_free']
    }),
    b({
        name: 'ffi_callback',
        category: 'C FFI',
        signatures: ['ffi_callback(sig, fn)'],
        params: [
            { name: 'sig', doc: 'Type signature `"<ret>:<t0>,<t1>,..."` with up to 6 argument types (`void`, `i8`..`u64`, `f32`, `f64`, `ptr`, `str`).' },
            { name: 'fn', doc: 'An OMG callable (proc, closure, or callable object) to invoke when native C code calls the returned pointer.' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Wraps an OMG callable as a native C function pointer matching `sig`.',
        details: 'Wrap an OMG callable (proc, closure, or callable object) as a native C function pointer (`int`) matching signature `sig` (`"<ret>:<t0>,<t1>,..."`, up to 6 typed args: `void`, `i8`..`u64`, `f32`, `f64`, `ptr`, `str`). Up to 64 active callbacks may be registered simultaneously; release with `ffi_callback_free(cb_ptr)`.',
        returns: 'An int native C function pointer address.',
        returnType: 'int',
        raises: [
            'TypeError: `sig` is not a string, or `fn` is not callable.',
            'ValueError: `sig` is invalid, more than 6 argument types are given, or all 64 callback slots are in use.',
            'SystemError.Unsupported: there is no FFI here (JavaScript, the VM on Linux).'
        ],
        platform: 'Supported on native Windows x86-64, VM, and `--target c` on all platforms; JavaScript raises `SystemError.Unsupported`.',
        example: 'proc add(a, b) {\n    return a + b\n}\nalloc cb := ffi_callback("i32:i32,i32", add)\nemit ffi_call(cb, "i32:i32,i32", [10, 32])\nffi_callback_free(cb)',
        runnable: false,
        see: ['ffi_callback_free', 'ffi_call', 'ffi_sym']
    }),
    b({
        name: 'ffi_callback_free',
        category: 'C FFI',
        signatures: ['ffi_callback_free(cb_ptr)'],
        params: [
            { name: 'cb_ptr', doc: 'A callback function pointer returned by `ffi_callback`, or `0` (no-op).' }
        ],
        minArgs: 1, maxArgs: 1,
        summary: 'Releases a native C callback slot allocated by `ffi_callback`.',
        details: 'Release a native callback slot previously allocated by `ffi_callback` so the slot and referenced OMG callable can be reclaimed. Passing `0` is a no-op; passing an unknown pointer raises `ValueError`.',
        returns: 'Nothing (`none`).',
        returnType: 'none',
        raises: [
            'TypeError: `cb_ptr` is not an int.',
            'ValueError: `cb_ptr` is not an active callback pointer.',
            'SystemError.Unsupported: there is no FFI here (JavaScript, the VM on Linux).'
        ],
        platform: 'Supported on native Windows x86-64, VM, and `--target c` on all platforms; JavaScript raises `SystemError.Unsupported`.',
        example: 'proc on_tick(n) {\n    return n + 1\n}\nalloc cb := ffi_callback("i32:i32", on_tick)\nffi_callback_free(cb)\nffi_callback_free(0)',
        runnable: false,
        see: ['ffi_callback', 'ffi_call']
    }),

    // --- Reflection ---------------------------------------------------------
    b({
        name: 'type_of',
        category: 'Reflection',
        signatures: ['type_of(value)'],
        params: [{ name: 'value', doc: 'Any value.' }],
        minArgs: 1, maxArgs: 1,
        summary: 'What kind of value this is, as a small int.',
        details: '`0` none (what a proc that returns nothing gives), `1` bool, `2` int, `3` float, `4` string, `5` list (a byte list too), `6` dict (a frozen one too), `7` proc. It is a number and not a name because the programs that need it, such as an interpreter looking at every value it handles, ask millions of times a second.',
        returns: 'An int from 0 to 7.',
        returnType: 'int',
        example: 'emit type_of(42)              # → 2\nemit type_of(4.2)             # → 3\nemit type_of("forty-two")     # → 4\nemit type_of([4, 2])          # → 5\nemit type_of({four: 2})       # → 6',
        see: ['length']
    }),
    b({
        name: 'same',
        category: 'Reflection',
        signatures: ['same(a, b)'],
        params: [{ name: 'a', doc: 'Any value.' }, { name: 'b', doc: 'Any value.' }],
        minArgs: 2, maxArgs: 2,
        summary: 'Are these one and the same list, dict, object or proc?',
        details: '`==` compares what is in two lists or dicts; this asks whether they are one, so that a change of one is seen in the other. Strings, numbers, bools and `none` have no place of their own: they are the same when they are of one kind and equal. The class of an object is not asked for its `__eq__`.',
        returns: '`true` or `false`.',
        returnType: 'bool',
        example: 'alloc a := [1]\nalloc b := a\nemit same(a, b)               # → true\nemit same(a, [1])             # → false\nemit a == [1]                 # → true',
        see: ['type_of']
    }),
    b({
        name: 'call_builtin',
        category: 'Reflection',
        signatures: ['call_builtin(name, args)'],
        params: [
            { name: 'name', doc: 'The builtin\'s name, as a string.' },
            { name: 'args', doc: 'A list of its arguments (at most three).' }
        ],
        minArgs: 2, maxArgs: 2,
        summary: 'Calls a builtin by name.',
        details: 'The interpreter written in OMG uses it to pass builtin calls on to the runtime underneath. Rarely useful elsewhere.',
        returns: 'Whatever the builtin returns.',
        returnType: 'any',
        raises: ['TypeError: there is no builtin of that name.'],
        example: 'emit call_builtin("length", ["abc"])    # → 3'
    }),
    b({
        name: 'traceback',
        category: 'Errors',
        signatures: ['traceback()'],
        params: [],
        minArgs: 0, maxArgs: 0,
        summary: 'Where the error came from that an `except` block has caught.',
        details: 'What would have been printed if nothing had caught it, without its last line: `Traceback (most recent call last):` and a line for each call, from the proc with the `try` on. The text of the error is what `except` gives.\n\nOutside an `except` block it is about the error that was caught last, and empty if there was none.',
        returns: 'The lines as one string.',
        returnType: 'string',
        example: 'try {\n    emit 1 / 0\n} except err {\n    emit traceback()\n    emit err\n}',
        see: ['raise']
    })
];

/** `panic` and `raise` are not in the builtin table: they compile to a RAISE instruction. */
export const RAISERS: readonly BuiltinDoc[] = [
    b({
        name: 'panic',
        category: 'Errors',
        signatures: ['panic(message)'],
        params: [{ name: 'message', doc: 'What went wrong.' }],
        minArgs: 0, maxArgs: 1,
        summary: 'Raises a RuntimeError with the given message.',
        details: 'Inside `try` the error goes to the `except` block, as the string `"RuntimeError: message"`. Uncaught, the program prints a traceback and exits with status 1. `raise(message)` is the same thing.',
        returns: 'Does not return.',
        returnType: 'never',
        example: 'proc divide(a, b) {\n    if b == 0 {\n        panic("division by zero")\n    }\n    return a / b\n}\n\ntry {\n    emit divide(10, 0)\n} except err {\n    emit err                  # → RuntimeError: division by zero\n}',
        see: ['raise', 'exit_with_error']
    }),
    b({
        name: 'raise',
        category: 'Errors',
        signatures: ['raise(message)', 'raise(kind, message)', 'raise()'],
        params: [
            { name: 'kind', doc: 'The kind of the error: a name such as `"ValueError"`, or one of your own. Without it the kind is RuntimeError.' },
            { name: 'message', doc: 'What went wrong.' }
        ],
        minArgs: 0, maxArgs: 2,
        summary: 'Raises an error with the given message, of the given kind.',
        details: 'Inside `try` the error goes to the `except` block, as the string `"Kind: message"`. Uncaught, the program prints a traceback and exits with status 1.\n\n`raise()` inside an `except` block raises the error that was caught again, as if it had not been: a traceback shows where it began.',
        returns: 'Does not return.',
        returnType: 'never',
        example: 'proc port(text) {\n    alloc n := int(text)\n    if n > 65535 { raise("ValueError", "no such port: " + n) }\n    return n\n}\n\ntry {\n    emit port("70000")\n} except err: ValueError {\n    emit err                  # → ValueError: no such port: 70000\n}',
        see: ['panic', 'traceback']
    })
];

const BY_NAME = new Map<string, BuiltinDoc>();
for (const d of BUILTINS) BY_NAME.set(d.name, d);
const RAISER_BY_NAME = new Map<string, BuiltinDoc>();
for (const d of RAISERS) RAISER_BY_NAME.set(d.name, d);

export function builtin(name: string): BuiltinDoc | undefined {
    return BY_NAME.get(name);
}

export function raiser(name: string): BuiltinDoc | undefined {
    return RAISER_BY_NAME.get(name);
}

/** Either kind: what a call to `name(...)` means when nothing else is said. */
export function callable(name: string): BuiltinDoc | undefined {
    return BY_NAME.get(name) ?? RAISER_BY_NAME.get(name);
}

export function isBuiltin(name: string): boolean {
    return BY_NAME.has(name);
}

/** Internal raise helpers the toolchain's own sources use. */
export function isInternalRaiser(name: string): boolean {
    return /^_omg_vm_[a-z_]+_error_handle$/.test(name);
}

export interface GlobalDoc {
    name: string;
    type: ValueType;
    summary: string;
    details: string;
    example?: string;
}

export const RESERVED_GLOBALS: readonly GlobalDoc[] = [
    {
        name: 'args',
        type: 'list',
        summary: 'The command line, as a list of strings.',
        details: '`args[0]` is the program itself (the script, or the built executable). What the user typed after it starts at `args[1]`.',
        example: 'if length(args) < 2 {\n    emit "usage: " + args[0] + " <name>"\n} else {\n    emit "hello, " + args[1]\n}'
    },
    {
        name: 'module_file',
        type: 'string',
        summary: 'Path of the running script, or of the executable for a built program.',
        details: 'Useful for finding files that sit next to the program.'
    },
    {
        name: 'current_dir',
        type: 'string',
        summary: 'The directory the program was started from.',
        details: 'Relative paths given to `read_file`, `file_open` and the other file builtins are looked up from here.'
    }
];

const GLOBAL_BY_NAME = new Map<string, GlobalDoc>();
for (const g of RESERVED_GLOBALS) GLOBAL_BY_NAME.set(g.name, g);

export function reservedGlobal(name: string): GlobalDoc | undefined {
    return GLOBAL_BY_NAME.get(name);
}

// --- Raw mode -----------------------------------------------------------------
//
// The x86-64 runtime (src/runtime/x64/*.omg) is written in OMG compiled
// under different rules: every value is one untyped 64-bit word and
// memory is reached through reserved names. See docs/06-runtime.md.

export interface RawOpDoc {
    name: string;
    signature: string;
    argc: number;
    summary: string;
}

function raw(signature: string, summary: string): RawOpDoc {
    const name = signature.slice(0, signature.indexOf('('));
    const inside = signature.slice(signature.indexOf('(') + 1, -1).trim();
    return { name, signature, argc: inside === '' ? 0 : inside.split(',').length, summary };
}

export const RAW_OPS: readonly RawOpDoc[] = [
    raw('__peek8(addr)', 'Reads the byte at a memory address.'),
    raw('__peek16(addr)', 'Reads the 16-bit word at a memory address.'),
    raw('__peek32(addr)', 'Reads the 32-bit word at a memory address.'),
    raw('__peek64(addr)', 'Reads the 64-bit word at a memory address.'),
    raw('__poke8(addr, value)', 'Writes a byte to a memory address.'),
    raw('__poke16(addr, value)', 'Writes a 16-bit word to a memory address.'),
    raw('__poke32(addr, value)', 'Writes a 32-bit word to a memory address.'),
    raw('__poke64(addr, value)', 'Writes a 64-bit word to a memory address.'),
    raw('__memcpy(dst, src, n)', 'Copies `n` bytes from `src` to `dst`.'),
    raw('__memset(dst, byte, n)', 'Fills `n` bytes at `dst` with one byte value.'),
    raw('__memcmp(a, b, n)', 'Compares `n` bytes at two addresses.'),
    raw('__udiv(a, b)', 'Unsigned 64-bit division.'),
    raw('__umod(a, b)', 'Unsigned 64-bit remainder.'),
    raw('__ult(a, b)', 'Unsigned less-than.'),
    raw('__lsr(x, n)', 'Logical (zero-filling) shift right.'),
    raw('__mulhi(a, b)', 'The high 64 bits of a 128-bit product.'),
    raw('__fadd(a, b)', 'Adds two floats given as bit patterns.'),
    raw('__fsub(a, b)', 'Subtracts two floats given as bit patterns.'),
    raw('__fmul(a, b)', 'Multiplies two floats given as bit patterns.'),
    raw('__fdiv(a, b)', 'Divides two floats given as bit patterns.'),
    raw('__flt(a, b)', 'Float less-than.'),
    raw('__fle(a, b)', 'Float less-than-or-equal.'),
    raw('__feq(a, b)', 'Float equality.'),
    raw('__i2f(n)', 'Converts an integer to the bits of a float.'),
    raw('__f2i(f)', 'Converts the bits of a float to an integer.'),
    raw('__fsqrt(f)', 'Float square root.'),
    raw('__fsin(f)', 'Float sine.'),
    raw('__fcos(f)', 'Float cosine.'),
    raw('__ftan(f)', 'Float tangent.'),
    raw('__flog(f)', 'Float natural logarithm.'),
    raw('__fpow(a, b)', 'Float power.'),
    raw('__syscall(number, a, b, c, d, e, f)', 'Makes a Linux system call with six arguments.'),
    raw('__rsp()', 'The stack pointer.'),
    raw('__rbp()', 'The frame pointer.'),
    raw('__unwind(rsp, rbp, target, a, b)', 'Resets the stack and frame pointers and jumps to `target`: how a raised error reaches its handler.'),
    raw('__switch(save, sp, start)', 'Goes over to another stack: `save` gets where this one stands, `sp` is what was saved there, or the top of a new stack on which the proc at `start` is called.'),
    raw('__sym(name)', 'The address of a named proc or data item. Takes a string literal.'),
    raw('__brk()', 'A breakpoint instruction (`int3`).'),
    raw('__import(name)', 'A Windows system function, named as `"kernel32.dll!WriteFile"`. Windows only.')
];

const RAW_BY_NAME = new Map<string, RawOpDoc>();
for (const r of RAW_OPS) RAW_BY_NAME.set(r.name, r);

export function rawOp(name: string): RawOpDoc | undefined {
    const known = RAW_BY_NAME.get(name);
    if (known) return known;
    let m = /^__icall([0-6])$/.exec(name);
    if (m) {
        const n = Number(m[1]);
        const ps = ['addr'].concat(Array.from({ length: n }, (_, i) => 'a' + (i + 1)));
        return { name, signature: name + '(' + ps.join(', ') + ')', argc: n + 1, summary: 'Calls the proc at an address with ' + n + ' argument' + (n === 1 ? '' : 's') + '.' };
    }
    m = /^__wincall(\d|1[0-2])$/.exec(name);
    if (m) {
        const n = Number(m[1]);
        const ps = ['fn'].concat(Array.from({ length: n }, (_, i) => 'a' + (i + 1)));
        return { name, signature: name + '(' + ps.join(', ') + ')', argc: n + 1, summary: 'Calls a Windows system function (from `__import`) with ' + n + ' argument' + (n === 1 ? '' : 's') + '.' };
    }
    return undefined;
}
