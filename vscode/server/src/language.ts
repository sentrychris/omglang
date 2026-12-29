// Hover text for keywords, operators and the file header: the parts of
// the language that are not a name you can look up.
//
// Every example is run through bin/omg by test/builtins.test.ts.

export interface KeywordDoc {
    word: string;
    /** How it is written. */
    syntax: string;
    summary: string;
    details?: string;
    example?: string;
    runnable?: boolean;
}

export const KEYWORD_DOCS: readonly KeywordDoc[] = [
    {
        word: 'alloc',
        syntax: 'alloc name := value\nalloc [a, b] := list_value',
        summary: 'Declares a new variable (or unpacks a list into variables).',
        details:
            'Every new name needs `alloc`; a plain `name := value` only changes a variable that already exists.\n\n' +
            '- At the top level of a file the variable is a global. Declaring the same global twice is a compile error.\n' +
            '- Inside a proc it is local to that proc, from this line to the end of the proc. There is no block scope: an `alloc` inside an `if` or a `loop` is still visible after it.\n' +
            '- An `alloc` in a proc with the name of a global makes a separate local that hides the global.\n' +
            '- Destructuring `alloc [a, [b, _]] := expr` unpacks a list of the exact length, skipping `_` wildcards.',
        example: 'alloc count := 0\ncount := count + 1\nemit count                    # → 1'
    },
    {
        word: 'proc',
        syntax: 'proc name(a, b) { ... }\nproc(a, b) { ... }',
        summary: 'Defines a function.',
        details:
            'Parameters have no defaults, and a call must pass exactly as many arguments. A type may stand behind a name and behind the `)`: `proc add(a: Int, b: Int): Int`. It is tested when the program runs. A proc that ends without `return` gives back `none`.\n\n' +
            'Procs are values: pass them around by name, or write an anonymous `proc(a, b) { ... }` expression. A proc written inside another proc is a closure and shares the variables the outer proc had declared *above* it.',
        example: 'proc make_counter() {\n    alloc n := 0\n    proc tick() {\n        n := n + 1\n        return n\n    }\n    return tick\n}\n\nalloc next := make_counter()\nemit next()                   # → 1\nemit next()                   # → 2'
    },
    {
        word: 'return',
        syntax: 'return value\nreturn',
        summary: 'Leaves the proc and hands a value back to the caller.',
        details:
            'Bare `return` (with no expression on the same line) returns `none`. Only allowed inside a proc.\n\n' +
            '`return f(x)` to a top-level proc is a true tail call, so recursion written that way can go as deep as it likes.',
        example: 'proc sign(n) {\n    if n < 0 {\n        return -1\n    }\n    return 1\n}\nemit sign(-5)                 # → -1'
    },
    {
        word: 'yield',
        syntax: 'yield value',
        summary: 'Hands out a value from a proc that a `for` goes through, and waits there until the next one is wanted.',
        details:
            'A call of a proc with a `yield` in it runs nothing yet: it gives a `Generator`. `for x in g` runs it from one `yield` to the next, and ends it when the loop ends, also by `break`, `return` or an error: its `finally` and `defer` are carried out. A generator can be gone through once; calling the proc again gives a new one.\n\n' +
            '`g.next()` gives the next value, or `none` (or its argument) when there is none left; `g.close()` ends it. `return` in such a proc has no value. `yield` is a word only at the beginning of a statement with a value behind it.',
        example: 'proc countdown(n) {\n    loop n > 0 {\n        yield n\n        n -= 1\n    }\n}\nfor x in countdown(3) { emit x }      # → 3, 2, 1\nemit [x * x for x in countdown(3)]    # → [9, 4, 1]'
    },
    {
        word: 'if',
        syntax: 'if condition { ... } elif condition { ... } else { ... }',
        summary: 'Runs a block when a condition is truthy.',
        details:
            'Falsy values are `false`, `none`, `0`, `0.0`, `""`, `[]` and `{}`. Everything else is truthy.\n\n' +
            'The `{` goes on the same line as the condition. `elif`, `else if` and `else` may follow the `}` on the same line or the next.',
        example: 'alloc score := 75\nif score >= 90 {\n    emit "A"\n} elif score >= 70 {\n    emit "C"                  # → C\n} else {\n    emit "F"\n}'
    },
    {
        word: 'elif',
        syntax: '} elif condition { ... }',
        summary: 'Another condition to try when the ones before it were falsy.',
        details: 'Also accepted as `else if`. May follow the closing `}` on the same line or the next.',
        example: 'alloc n := 0\nif n < 0 {\n    emit "negative"\n} elif n == 0 {\n    emit "zero"               # → zero\n} else {\n    emit "positive"\n}'
    },
    {
        word: 'else',
        syntax: '} else { ... }',
        summary: 'The fallback block for an `if` chain or a `match` statement.',
        details: 'In an `if`, may follow the closing `}` on the same line or the next; `else if condition { ... }` is equivalent to `elif`. In a `match`, runs when no `case` arm matched.',
        example: 'if length(args) > 5 {\n    emit "many"\n} else {\n    emit "few"                # → few\n}'
    },
    {
        word: 'match',
        syntax: 'match value {\n    case a, b { ... }\n    else { ... }\n}',
        summary: 'Compares a value against `case` arms and runs the first match.',
        details:
            'The subject expression is evaluated once. Each `case` lists one or more expressions separated by commas, tested in order with `==`. Only the first matching arm runs (no fallthrough); an optional `else` block runs when no `case` matched.',
        example: 'alloc n := 2\nmatch n {\n    case 0 {\n        emit "zero"\n    }\n    case 1, 2 {\n        emit "small"          # → small\n    }\n    else {\n        emit "other"\n    }\n}'
    },
    {
        word: 'case',
        syntax: 'case expr1, expr2 { ... }',
        summary: 'An arm inside a `match` statement.',
        details:
            'Lists one or more pattern expressions separated by commas (trailing comma allowed). Tested with `==` against the `match` subject in order; the first matching arm runs its block.',
        example: 'match "hi" {\n    case "hi", "hello" {\n        emit "greeting"       # → greeting\n    }\n}'
    },
    {
        word: 'loop',
        syntax: 'loop condition { ... }',
        summary: 'Repeats a block while a condition is truthy.',
        details: 'The `while` of other languages. `loop true { ... }` runs until a `break` or a `return`.',
        example: 'alloc i := 0\nloop i < 3 {\n    i := i + 1\n}\nemit i                        # → 3'
    },
    {
        word: 'for',
        syntax: 'for item in sequence { ... }\nfor k, v in dict_or_seq { ... }\nfor [a, b] in pairs { ... }\n[expr for item in sequence if cond]\n{k: v for item in sequence if cond}',
        summary: 'Walks the items of a list, range, string, or dict, or builds a list or dict comprehension.',
        details:
            'The sequence is evaluated once, before the first turn. In a `for` statement, loop variables are declared for you and stay visible after the loop; in a list or dict comprehension, loop variables are scoped to the comprehension.\n\n' +
            'With one target: yields items of a list or range, characters of a string, or keys of a dict.\n' +
            'With two targets (`for a, b in x`): yields `(index, item)` for a list, range or string, and `(key, value)` for a dict.\n' +
            'Either target may be a destructuring pattern like `[a, b]` (with `_` wildcards).',
        example: 'alloc total := 0\nfor n in [1, 2, 3] {\n    total := total + n\n}\nemit total                    # → 6'
    },
    {
        word: 'in',
        syntax: 'x in collection\nx not in collection\nfor item in sequence { ... }',
        summary: 'Tests membership in a list, string, dict or range, or introduces the iterable in `for` loops and list comprehensions.',
        details: 'As an operator (`x in c` / `x not in c`), checks for a key in a dict, a substring in a string, an item in a list or byte list, or an integer in a range. Always returns a bool.',
        example: 'emit "a" in {a: 1}            # → true\nemit 3 in 1..5                # → true\nemit 9 not in [1, 2, 3]       # → true'
    },
    {
        word: 'break',
        syntax: 'break',
        summary: 'Leaves the innermost `loop` or `for` at once.',
        example: 'alloc n := 1\nloop true {\n    if n > 100 {\n        break\n    }\n    n := n * 2\n}\nemit n                        # → 128'
    },
    {
        word: 'continue',
        syntax: 'continue',
        summary: 'Skips the rest of the body and goes on with the next turn of the loop.',
        details: 'In a `loop` that means back to the condition, so move the counter on first.',
        example: 'alloc odd := []\nfor n in [1, 2, 3, 4, 5] {\n    if n % 2 == 0 {\n        continue\n    }\n    append(odd, n)\n}\nemit odd                      # → [1, 3, 5]'
    },
    {
        word: 'emit',
        syntax: 'emit value',
        summary: 'Prints a value and ends the line.',
        details: 'Takes one expression of any kind. Join pieces with `+`, which turns the other side into text when one side is a string. For output without a newline use `print(text)`.',
        example: 'emit "total: " + 42            # → total: 42\nemit [1, "two", 3.0]           # → [1, two, 3.0]'
    },
    {
        word: 'facts',
        syntax: 'facts condition',
        summary: 'Asserts that a condition holds.',
        details: 'Nothing happens when it is truthy. Otherwise it raises an AssertionError, which stops the program unless a `try` catches it. The staple of test files.',
        example: 'facts 1 + 1 == 2\ntry {\n    facts 1 + 1 == 3\n} except err {\n    emit err                  # → AssertionError: assertion failed\n}'
    },
    {
        word: 'try',
        syntax: 'try { ... } except err { ... }\ntry { ... } except err: KeyError | IndexError { ... } except err { ... }\ntry { ... } finally { ... }\ntry { ... } except err { ... } finally { ... }',
        summary: 'Runs a block, optionally catches errors in `except`, and optionally runs cleanup in `finally`.',
        details:
            'The error arrives as a string, `"Kind: message"`. The kinds are RuntimeError (from `panic(text)` and `raise(text)`), TypeError, ValueError, IndexError, KeyError, ZeroDivisionError, AssertionError, UndefinedIdentError, FrozenWriteError and ModuleImportError, and those that programs make with `raise("ConfigError", text)`. The wording after the kind is not part of the language: test for the kind.\n\n' +
            'A `try` block must be followed by one `except` or more, `finally`, or both. The first `except` that takes the kind of the error runs. An error that none of them takes goes on.',
        example: 'try {\n    alloc xs := [1, 2, 3]\n    emit xs[99]\n} except err: KeyError {\n    emit "no such key"\n} except err {\n    emit "caught: " + err[0:10]   # → caught: IndexError\n}'
    },
    {
        word: 'except',
        syntax: '} except err { ... }\n} except err: KeyError | IndexError { ... }',
        summary: 'The block that runs when the `try` block before it raised an error.',
        details: 'The name after `except` receives the error as a string, `"Kind: message"`. Leave the name out (`} except { ... }`) when you do not need it.\n\nWith kinds behind a colon it takes errors of these kinds only, and more than one `except` can follow a `try`. One without kinds comes last. `raise()` in the block raises the same error again.',
        example: 'try {\n    raise("ConfigError", "no port")\n} except err: ConfigError {\n    emit err                  # → ConfigError: no port\n} except {\n    raise()\n}'
    },
    {
        word: 'finally',
        syntax: '} finally { ... }',
        summary: 'Cleanup block after `try` (with or without `except`) that always runs.',
        details: 'Runs whether the `try` / `except` block finishes normally, returns, breaks, continues, or raises an error. Uncaught errors propagate with their original error kind after `finally` finishes.',
        example: 'alloc log := []\ntry {\n    append(log, "try")\n} finally {\n    append(log, "finally")\n}\nemit log                      # → [try, finally]'
    },
    {
        word: 'defer',
        syntax: 'defer statement\ndefer { ... }',
        summary: 'Does something when the block around it ends, however it ends.',
        details:
            'It is carried out at the end of the block, before a `return`, `break` or `continue` leaves it, and when an error does. Of several the last one comes first. The statement is worked out then, with the values that its variables have at that time.\n\n' +
            'In a loop it is carried out at the end of each turn, at the top level of a file when the file ends. `defer` is a word only in front of a statement; a proc or a variable can have that name.',
        example: 'proc work() {\n    emit "open"\n    defer emit "close"\n    emit "read"\n    return 1\n}\nemit work()                   # → open, read, close, 1'
    },
    {
        word: 'class',
        syntax: 'class Name [extends Parent] {\n    alloc field := value\n    static alloc shared := value\n    proc init(x) { ... }\n    proc method() { ... }\n    static proc helper() { ... }\n}',
        summary: 'Defines a first-class class with fields, methods, static members and optional inheritance.',
        details:
            'Calling `Name(args...)` creates a new instance, initializes per-instance `alloc` fields, and runs `proc init(...)` if defined. Classes are first-class values and can be passed around, stored in variables, or exported from modules.\n\n' +
            'Define `proc __call__(...)` on a class to make its instances callable.',
        example: 'class Greeter {\n    alloc prefix := "Hi"\n    proc init(name) {\n        self.name := name\n    }\n    proc say() {\n        return f"{self.prefix}, {self.name}!"\n    }\n}\nalloc g := Greeter("Ada")\nemit g.say()                  # → Hi, Ada!'
    },
    {
        word: 'extends',
        syntax: 'class Child extends Parent { ... }',
        summary: 'Inherits fields, methods, static members and `init` from a parent class.',
        details: 'The parent expression is evaluated when the `class` statement runs and must be a class. Child methods override parent methods and can call the parent implementation with `super.method(...)`.',
        example: 'class Base {\n    proc greet() { return "hello" }\n}\nclass Sub extends Base {\n    proc greet() { return super.greet() + "!" }\n}\nemit Sub().greet()            # → hello!'
    },
    {
        word: 'super',
        syntax: 'super.method(args...)',
        summary: 'Calls a method from the parent class on the current `self` instance.',
        details: 'Only valid inside an instance method of a class declared with `extends`. Always written as a method call `super.name(...)`.',
        example: 'class A {\n    proc tag() { return "A" }\n}\nclass B extends A {\n    proc tag() { return super.tag() + "+B" }\n}\nemit B().tag()                # → A+B'
    },
    {
        word: 'self',
        syntax: 'self.field\nself.method(args)',
        summary: 'Refers to the current class instance inside an instance method or instance field initializer.',
        details: 'Implicitly bound in every instance `proc` and instance `alloc` initializer. Cannot be reassigned (`self := ...`), and cannot be used outside an instance method or inside `static` members.',
        example: 'class Counter {\n    alloc n := 0\n    proc inc() {\n        self.n += 1\n        return self.n\n    }\n}\nalloc c := Counter()\nemit c.inc()                  # → 1'
    },
    {
        word: 'static',
        syntax: 'static alloc name := value\nstatic proc name(args) { ... }',
        summary: 'Declares a class-level field or method accessed on the class itself.',
        details: 'Only allowed inside a `class` body. Static members are inherited by subclasses and do not have access to `self` or `super`.',
        example: 'class Math {\n    static alloc PI := 3.14\n    static proc double(x) { return x * 2 }\n}\nemit Math.double(5)           # → 10'
    },
    {
        word: 'is',
        syntax: 'value is Class\nvalue is not Class',
        summary: 'Tests whether a value is an instance of a class (or any of its subclasses).',
        details: 'Walks the instance\'s class hierarchy and always returns a bool. The right-hand side must evaluate to a class, otherwise a TypeError is raised.',
        example: 'class Animal {}\nclass Dog extends Animal {}\nalloc d := Dog()\nemit d is Animal              # → true\nemit d is not Dog             # → false'
    },
    {
        word: 'import',
        syntax: 'import "path/to/file.omg" as name\nimport "std/json" as json',
        summary: 'Loads another file or standard library module and binds its top-level procs and variables under a name.',
        details:
            'Regular paths are relative to the file doing the importing. Paths starting with `"std/"` resolve against the standard library (`.omg` suffix optional). Use the module with a dot: `name.some_proc(1)`.\n\n' +
            '- A module runs once, however many files import it.\n' +
            '- The alias is read-only.\n' +
            '- A variable is copied when the import runs: later changes inside the module do not show through `name.value`. Export a proc that returns it instead.',
        example: 'import "std/json" as json\n\nemit json.stringify({ok: true})',
        runnable: false
    },
    {
        word: 'as',
        syntax: 'import "file.omg" as name',
        summary: 'Gives an imported module its name in this file.'
    },
    {
        word: 'and',
        syntax: 'a and b',
        summary: 'True when both sides are truthy.',
        details: 'The right side is not evaluated when the left is falsy. The result is always a bool, never one of the operands.',
        example: 'emit 1 < 2 and 2 < 3          # → true\nemit "x" and 0                # → false'
    },
    {
        word: 'or',
        syntax: 'a or b',
        summary: 'True when either side is truthy.',
        details: 'The right side is not evaluated when the left is truthy. The result is always a bool, never one of the operands.',
        example: 'emit 1 > 2 or 2 < 3           # → true\nemit "" or 0                  # → false'
    },
    {
        word: 'not',
        syntax: 'not a',
        summary: 'True when the value is falsy.',
        details: 'It binds looser than a comparison and tighter than `and`: `not a == b and c` reads as `(not (a == b)) and c`.',
        example: 'emit not true                 # → false\nemit not 5 > 3                # → false\nemit not []                   # → true'
    },
    {
        word: 'true',
        syntax: 'true',
        summary: 'The bool true.',
        details: 'In arithmetic it counts as 1.'
    },
    {
        word: 'false',
        syntax: 'false',
        summary: 'The bool false.',
        details: 'Also what several builtins return to say "nothing there" (`stdin_readline` at the end of input, a non-blocking `tcp_read`). Test for it with `== false`: an empty list or string is falsy too, but is not equal to `false`.'
    },
    {
        word: 'none',
        syntax: 'none',
        summary: 'The absence of a value.',
        details: 'Falsy, and equal only to `none`. Also what a proc returns when it ends without a `return` statement.'
    }
];

const KEYWORD_BY_WORD = new Map<string, KeywordDoc>();
for (const k of KEYWORD_DOCS) KEYWORD_BY_WORD.set(k.word, k);

export function keywordDoc(word: string): KeywordDoc | undefined {
    return KEYWORD_BY_WORD.get(word);
}

export interface OperatorDoc {
    symbol: string;
    name: string;
    summary: string;
    example?: string;
}

/** Binding strength, loosest first: the order `parse_expr` descends in. */
export const PRECEDENCE: readonly string[] = [
    '?:', '??', '|>', 'or', 'and', 'not', '== != < <= > >= in is', '.. ..=', '|', '^', '&', '<< >>', '+ -', '* / // %',
    'unary - + ~', '**', 'call, index, slice, .name'
];

export const OPERATOR_DOCS: Record<string, OperatorDoc> = {
    ASSIGN: {
        symbol: ':=',
        name: 'Assignment',
        summary: 'Gives a variable, a dict entry or a list slot a new value. After `alloc` it declares the variable; on its own the name must already exist, otherwise the program stops with an UndefinedIdentError.',
        example: 'alloc xs := [1, 2]\nxs[0] := 9\nalloc d := {}\nd.name := "omg"\nemit xs                       # → [9, 2]'
    },
    PLUS_ASSIGN: { symbol: '+=', name: 'Add and assign', summary: 'Shorthand for `target := target + value`, evaluating the target once.' },
    MINUS_ASSIGN: { symbol: '-=', name: 'Subtract and assign', summary: 'Shorthand for `target := target - value`, evaluating the target once.' },
    STAR_ASSIGN: { symbol: '*=', name: 'Multiply and assign', summary: 'Shorthand for `target := target * value`, evaluating the target once.' },
    SLASH_ASSIGN: { symbol: '/=', name: 'Divide and assign', summary: 'Shorthand for `target := target / value`, evaluating the target once.' },
    DSLASH_ASSIGN: { symbol: '//=', name: 'Floor divide and assign', summary: 'Shorthand for `target := target // value`, evaluating the target once.' },
    PERCENT_ASSIGN: { symbol: '%=', name: 'Remainder and assign', summary: 'Shorthand for `target := target % value`, evaluating the target once.' },
    AMP_ASSIGN: { symbol: '&=', name: 'Bitwise AND and assign', summary: 'Shorthand for `target := target & value`, evaluating the target once.' },
    PIPE_ASSIGN: { symbol: '|=', name: 'Bitwise OR and assign', summary: 'Shorthand for `target := target | value`, evaluating the target once.' },
    CARET_ASSIGN: { symbol: '^=', name: 'Bitwise XOR and assign', summary: 'Shorthand for `target := target ^ value`, evaluating the target once.' },
    SHL_ASSIGN: { symbol: '<<=', name: 'Shift left and assign', summary: 'Shorthand for `target := target << value`, evaluating the target once.' },
    SHR_ASSIGN: { symbol: '>>=', name: 'Shift right and assign', summary: 'Shorthand for `target := target >> value`, evaluating the target once.' },
    PLUS: {
        symbol: '+',
        name: 'Add, or join',
        summary: 'Adds numbers. With a string on either side it joins, turning the other side into text. With two lists it makes a new list of both.',
        example: 'emit 1 + 2                    # → 3\nemit "n = " + 5               # → n = 5\nemit [1] + [2]                # → [1, 2]'
    },
    MINUS: {
        symbol: '-',
        name: 'Subtract, or negate',
        summary: 'Subtracts numbers; in front of a value, negates it. An int result that does not fit in 64 bits raises a ValueError.',
        example: 'emit 10 - 3                   # → 7'
    },
    STAR: {
        symbol: '*',
        name: 'Multiply, or list spread',
        summary: 'Multiplies numbers. Inside a list literal, `[*xs, 3]` spreads the elements of `xs`. For exponentiation, use `**`.',
        example: 'emit 4 * 5                    # → 20'
    },
    STARSTAR: {
        symbol: '**',
        name: 'Exponentiation, or dict spread',
        summary: 'Raises the left number to the power of the right (right-associative: `2 ** 3 ** 2` is `512`, and `-2 ** 2` is `-4`). Inside a dict literal, `{**d, k: 1}` spreads all entries of `d`.',
        example: 'emit 2 ** 10                  # → 1024\nemit -2 ** 2                  # → -4\nemit 2 ** -1                  # → 0.5'
    },
    SLASH: {
        symbol: '/',
        name: 'Divide',
        summary: 'True division: the result is always a float. Use `//` to stay in ints. Dividing by zero raises a ZeroDivisionError.',
        example: 'emit 10 / 4                   # → 2.5'
    },
    DSLASH: {
        symbol: '//',
        name: 'Floor divide',
        summary: 'Divides and rounds down, towards minus infinity. Two ints give an int.',
        example: 'emit 10 // 3                  # → 3\nemit -7 // 2                  # → -4'
    },
    PERCENT: {
        symbol: '%',
        name: 'Remainder',
        summary: 'What is left over after `//`. The result has the sign of the divisor.',
        example: 'emit 10 % 3                   # → 1\nemit 7 % -2                   # → -1'
    },
    EQ: {
        symbol: '==',
        name: 'Equal',
        summary: 'Compares by value: lists and dicts are equal when their contents are, and `5 == 5.0` is true.',
        example: 'emit [1, 2] == [1, 2]         # → true'
    },
    NE: {
        symbol: '!=',
        name: 'Not equal',
        summary: 'The opposite of `==`.',
        example: 'emit 1 != 2                   # → true'
    },
    LT: { symbol: '<', name: 'Less than', summary: 'Orders two numbers, or two strings alphabetically.', example: 'emit "abc" < "abd"            # → true' },
    LE: { symbol: '<=', name: 'Less than or equal', summary: 'Orders two numbers, or two strings alphabetically.' },
    GT: { symbol: '>', name: 'Greater than', summary: 'Orders two numbers, or two strings alphabetically.' },
    GE: { symbol: '>=', name: 'Greater than or equal', summary: 'Orders two numbers, or two strings alphabetically.' },
    AMP: { symbol: '&', name: 'Bitwise AND', summary: 'Ints only: a float raises a TypeError. For logic, use `and`.', example: 'emit 6 & 3                    # → 2' },
    PIPE: { symbol: '|', name: 'Bitwise OR', summary: 'Ints only: a float raises a TypeError. For logic, use `or`.', example: 'emit 6 | 3                    # → 7' },
    CARET: { symbol: '^', name: 'Bitwise XOR', summary: 'Ints only. This is not a power operator: use `**` or `pow(a, b)`.', example: 'emit 6 ^ 3                    # → 5' },
    TILDE: { symbol: '~', name: 'Bitwise NOT', summary: 'Flips every bit of an int. For logic, use `not`.', example: 'emit ~1                       # → -2' },
    SHL: { symbol: '<<', name: 'Shift left', summary: 'Shifts the bits of an int to the left.', example: 'emit 1 << 3                   # → 8' },
    SHR: { symbol: '>>', name: 'Shift right', summary: 'Shifts the bits of an int to the right.', example: 'emit 16 >> 2                  # → 4' },
    DOT: {
        symbol: '.',
        name: 'Member access',
        summary: '`d.name` is the same as `d["name"]`: it reads a dict entry, or a proc or variable of an imported module. A missing key raises a KeyError.',
        example: 'alloc person := {name: "Ada"}\nemit person.name              # → Ada'
    },
    DOTDOT: {
        symbol: '..',
        name: 'Exclusive range',
        summary: 'Integers from the start up to, not including, the end (`a..b`). In a `for` loop or list comprehension it runs with no list allocation; elsewhere it builds a list of ints. Empty when `a >= b`.',
        example: 'emit 0..4                     # → [0, 1, 2, 3]'
    },
    DOTDOTEQ: {
        symbol: '..=',
        name: 'Inclusive range',
        summary: 'Integers from the start up to and including the end (`a..=b`). Safe up to `i64::MAX` without overflow. Empty when `a > b`.',
        example: 'emit 1..=4                    # → [1, 2, 3, 4]'
    },
    QUESTION: {
        symbol: '?:',
        name: 'Ternary conditional',
        summary: '`cond ? then_expr : else_expr` evaluates `cond` and returns `then_expr` if truthy, otherwise `else_expr`. Right-associative; only the chosen branch is evaluated.',
        example: 'emit true ? "yes" : "no"      # → yes\nemit 0 ? 1 : 2                # → 2'
    },
    QQ: {
        symbol: '??',
        name: 'Nullish coalescing',
        summary: 'Returns the left operand if it is not `none`, otherwise evaluates and returns the right operand. `false`, `0`, `""`, `[]` and `{}` are not nullish.',
        example: 'emit none ?? 42               # → 42\nemit 0 ?? 42                  # → 0\nemit false ?? true            # → false'
    },
    PIPE_GT: {
        symbol: '|>',
        name: 'Pipe',
        summary: 'Passes the left value as the first argument to the right-hand call or callable: `x |> f` becomes `f(x)`, and `x |> f(a)` becomes `f(x, a)`.',
        example: 'proc dbl(x) { return x * 2 }\nemit 5 |> dbl                 # → 10\nemit "hello" |> length        # → 5'
    },
    COLON: {
        symbol: ':',
        name: 'Key separator, slice, or ternary',
        summary: 'Separates a key from its value in a dict literal or dict comprehension, the two branches of a ternary `cond ? a : b`, and bounds/step in a slice: `xs[a:b]` takes items `a` up to `b`, `xs[a:b:step]` steps by `step`, and `xs[::-1]` reverses a sequence.',
        example: 'emit "hello"[1:4]             # → ell\nemit "hello"[::-1]            # → olleh'
    }
};

export const HEADER_DOC =
    '**`;;;omg`** file header\n\n' +
    'Marks a file as OMG source. It goes on the first line that is not blank. ' +
    'It is a convention: the compiler accepts a file without it.';

/**
 * Names from other languages that OMG reads as ordinary identifiers.
 * Written as a statement they do nothing, so say what to write instead.
 */
export const FOREIGN_WORDS: Record<string, string> = {
    while: 'OMG spells this `loop condition { ... }`.',
    until: 'OMG spells this `loop not condition { ... }`.',
    foreach: 'OMG spells this `for item in sequence { ... }`.',
    def: 'A function is written `proc name(args) { ... }`.',
    fn: 'A function is written `proc name(args) { ... }`.',
    func: 'A function is written `proc name(args) { ... }`.',
    fun: 'A function is written `proc name(args) { ... }`.',
    function: 'A function is written `proc name(args) { ... }`.',
    var: 'A variable is declared with `alloc name := value`.',
    let: 'A variable is declared with `alloc name := value`.',
    const: 'A variable is declared with `alloc name := value`.',
    elseif: 'OMG spells this `elif`.',
    elsif: 'OMG spells this `elif`.',
    switch: 'OMG spells this `match value { case ... { ... } else { ... } }`.',
    throw: 'Raise an error with `panic(message)`.',
    catch: 'Errors are caught with `try { ... } except err { ... }`.',
    assert: 'An assertion is written `facts condition`.',
    echo: 'Print with `emit value`.',
    puts: 'Print with `emit value`.',
    println: 'Print with `emit value`.',
    struct: 'OMG has no structs. Use a `class` or a dict (`{x: 1, y: 2}`).',
    pass: 'OMG has no `pass`: an empty block `{ }` is fine.',
    end: 'Blocks end with `}`.',
    then: 'Blocks are wrapped in `{ }`.',
    do: 'Blocks are wrapped in `{ }`.',
    null: 'OMG has no `null`. Use `none` or `false`.',
    nil: 'OMG has no `nil`. Use `none` or `false`.',
    None: 'OMG spells this lowercase: `none`.',
    undefined: 'OMG has no `undefined`. Use `none` or `false`.',
    True: 'Booleans are lowercase: `true`.',
    False: 'Booleans are lowercase: `false`.'
};

/** What people write in a type who know the kind by another name. */
export const TYPE_OTHER_NAMES: Record<string, string> = {
    none: 'None', nil: 'None', null: 'None', void: 'None',
    bool: 'Bool', boolean: 'Bool', Boolean: 'Bool',
    int: 'Int', integer: 'Int', Integer: 'Int',
    float: 'Float', double: 'Float', Double: 'Float',
    str: 'String', string: 'String', Str: 'String', Text: 'String',
    list: 'List', array: 'List', Array: 'List',
    bytes: 'Bytes', bytearray: 'Bytes', ByteArray: 'Bytes',
    dict: 'Dict', map: 'Dict', Map: 'Dict',
    func: 'Proc', Function: 'Proc', any: 'Any'
};
