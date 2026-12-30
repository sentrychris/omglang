#!/bin/bash
# Malformed programs fail cleanly: a SyntaxError on stderr, exit code
# 1, never a crash, and the same diagnostic from every command that
# compiles (run, --compile, --build).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Syntax: malformed programs fail cleanly"

bad_program() {
    local name="$1" body="$2" want="$3" out rc other
    printf ';;;omg\n%b' "$body" > "$TMPDIR_TEST/bad.omg"
    out=$("$OMG_NATIVE" "$TMPDIR_TEST/bad.omg" 2>&1 | tr -d '\r')
    "$OMG_NATIVE" "$TMPDIR_TEST/bad.omg" >/dev/null 2>&1; rc=$?
    case "$out" in
        SyntaxError:*"$want"*)
            if [ "$rc" = 1 ]; then
                pass "$name"
            else
                fail "$name" "exit code $rc, expected 1"
            fi ;;
        *) fail "$name" "$out" ;;
    esac
    # Nothing is written when the program does not compile, and the
    # other commands say the same thing.
    rm -f "$TMPDIR_TEST/bad.omgb" "$TMPDIR_TEST/bad-built" "$TMPDIR_TEST/bad-built.exe"
    other=$("$OMG_NATIVE" --compile "$TMPDIR_TEST/bad.omg" "$TMPDIR_TEST/bad.omgb" 2>&1 | tr -d '\r')
    if [ "$other" != "$out" ] || [ -f "$TMPDIR_TEST/bad.omgb" ]; then
        fail "$name (--compile says the same and writes nothing)" "$other"
    fi
    other=$("$OMG_NATIVE" --build "$TMPDIR_TEST/bad.omg" "$TMPDIR_TEST/bad-built" 2>&1 | tr -d '\r')
    if [ "$other" != "$out" ] || [ -f "$TMPDIR_TEST/bad-built" ] || [ -f "$TMPDIR_TEST/bad-built.exe" ]; then
        fail "$name (--build says the same and writes nothing)" "$other"
    fi
}

# No trailing newline on purpose: these used to index past the token
# stream.
bad_program "truncated import"          'import'                      "'import'"
bad_program "truncated alloc"           'alloc'                       "'alloc'"
bad_program "truncated attribute"       'emit x.'                     "'.'"
bad_program "truncated dict"            'alloc d := {'                "'<eof>'"
bad_program "truncated dict entry"      'alloc d := {a: 1,\n'         "Invalid dict key"
bad_program "truncated list"            'alloc xs := ['               "'<eof>'"
bad_program "truncated list, new line"  'alloc xs := [1,\n'           "'<eof>' on line 3"
bad_program "return at top level"       'return 5\n'                  "'return' outside of a proc"
bad_program "break outside a loop"      'break\n'                     "'break' outside of loop"
bad_program "unterminated comment"      'emit 1\n/* never closed\n'   "Unterminated block comment"
bad_program "unterminated string"       'emit "abc\n'                 "Unterminated string starting on line 2"
bad_program "int literal out of range"  'emit 9223372036854775808\n'  "Invalid integer literal"
bad_program "non-ASCII identifier"      'alloc caf\xc3\xa9 := 1\n'    "Unexpected character"
bad_program "duplicate top-level alloc" 'alloc x := 1\nalloc x := 2\n' "already declared"
bad_program "two parameters of one name" 'proc f(a, b, a) { return a }\n' "Two parameters are called 'a'"
bad_program "the same in a nested proc"   'proc f() { return proc(x: Int, x := 2) { return x } }\n' "Two parameters are called 'x'"
# Elements need commas.
bad_program "list without commas"       'emit [1 2 3]\n'              "Expected ']'"
bad_program "dict without commas"       'emit {a: 1 b: 2}\n'          "Expected '}'"
bad_program "call without commas"       'emit pow(2 3)\n'             "Expected ')'"
bad_program "slice with too many colons" 'emit "abc"[0:2:1:2]\n'        "Expected ']'"
# Numeric literals, escapes, and f-string errors.
bad_program "empty hex literal"         'emit 0x\n'                    "Empty hex literal"
bad_program "empty octal literal"       'emit 0o\n'                    "Empty octal literal"
bad_program "hex literal out of range"  'emit 0x8000000000000000\n'    "Invalid hex literal"
bad_program "octal literal out of range" 'emit 0o1000000000000000000000\n' "Invalid octal literal"
bad_program "invalid hex escape"        'emit "\\xZZ"\n'               "Invalid \\x escape sequence"
bad_program "invalid unicode surrogate" 'emit "\\uD800"\n'             "Invalid \\u escape sequence"
bad_program "invalid braced unicode"    'emit "\\u{110000}"\n'         "Invalid \\u escape sequence"
bad_program "lone rbrace in f-string"   'emit f"a } b"\n'              "Single '}' in f-string"
bad_program "empty f-string expr"       'emit f"{}"\n'                 "Empty expression in f-string"
bad_program "unterminated f-string expr" 'emit f"{1'                   "Unterminated expression in f-string"
bad_program "f-string: no format"        'emit f"{1:}"\n'               "Unknown format in f-string"
bad_program "f-string: an unknown format" 'emit f"{1:5q}"\n'            "Unknown format in f-string"
bad_program "f-string: no digits"        'emit f"{1:5.}"\n'             "Unknown format in f-string"
bad_program "f-string: an empty width"   'emit f"{1:{}}"\n'             "Unknown format in f-string"
bad_program "f-string: zeros and a side" 'emit f"{1:<05}"\n'            "The parts of this format do not go together"
bad_program "f-string: a base and digits" 'emit f"{1:.2x}"\n'           "The parts of this format do not go together"
bad_program "f-string: a format alone"   'emit f"{:5}"\n'               "Empty expression in f-string"
bad_program "for missing second ident"  'for k, in [1] {}\n'           "Expected identifier after ','"
# A nested proc cannot use a variable that its enclosing proc declares
# further down: the closure is built before that variable exists.
bad_program "nested proc reads a later local" \
    'proc outer() {\n  proc get() {\n    return late\n  }\n  alloc late := 1\n  return get()\n}\n' \
    "'late' is used in a nested proc before the enclosing proc declares it on line 4"
bad_program "nested proc reads a later local with the name of a builtin" \
    'proc outer() {\n  proc get() {\n    return hex\n  }\n  alloc hex := 1\n  return get()\n}\n' \
    "'hex' is used in a nested proc before the enclosing proc declares it on line 4"
bad_program "nested proc calls a later sibling" \
    'proc outer() {\n  proc a() {\n    return b()\n  }\n  proc b() {\n    return 1\n  }\n  return a()\n}\n' \
    "'b' is used in a nested proc before the enclosing proc declares it on line 4"
bad_program "a later local with the name of a builtin" \
    'proc outer() {\n  proc get() { return hex }\n  alloc hex := 3\n  return get()\n}\n' \
    "'hex' is used in a nested proc before the enclosing proc declares it on line 3"
bad_program "nested proc called with the wrong argument count" \
    'proc outer() {\n  proc f(a) {\n    return f(1, 2)\n  }\n  return f(1)\n}\n' \
    "function 'f' expects 1 argument, got 2"
bad_program "a call above a proc in an if" \
    'alloc n := length("x")\nproc g() { return f(1) }\nif n > 0 {\n  proc f(a, b) { return a }\n}\n' \
    "function 'f' expects 2 arguments, got 1 on line 3"
# Wave 5 syntax errors: ranges, ternary, comprehensions, destructuring,
# bare return, match/case, and membership.
bad_program "chained range"              'emit 1..2..3\n'                 "Range expressions cannot be chained"
bad_program "chained inclusive range"    'emit 1..=2..=3\n'               "Range expressions cannot be chained"
bad_program "incomplete range"           'emit 1..\n'                     "Unexpected token"
bad_program "ternary missing colon"      'emit true ? 1\n'                "Expected ':'"
bad_program "ternary missing else"       'emit true ? 1 :\n'              "Unexpected token"
bad_program "comprehension missing in"   'emit [x for x [1, 2]]\n'        "Expected 'in'"
bad_program "comprehension bad var"      'emit [x for 1 in [1]]\n'        "Expected identifier after 'for'"
bad_program "destr alloc non-ident"      'alloc [1, 2] := [1, 2]\n'       "Expected identifier or '[' in destructuring pattern"
bad_program "destr assign non-ident"     '[1, 2] := [1, 2]\n'             "Expected identifier or '[' in destructuring pattern"
bad_program "destr dup top-level"        'alloc a := 1\nalloc [a, b] := [2, 3]\n' "already declared"
bad_program "destr dup same pattern"     'alloc [a, a] := [1, 2]\n'       "already declared"
bad_program "bare return at top level"   'return\n'                       "'return' outside of a proc"
bad_program "match missing brace"        'match 1 case 1 {}\n'            "Expected '{'"
bad_program "match bad arm token"        'match 1 { emit 1 }\n'           "Expected 'case', 'else', or '}' in match statement"
bad_program "match case after else"      'match 1 { else {} case 1 {} }\n' "Expected '}'"
bad_program "match double else"          'match 1 { else {} else {} }\n'  "Expected '}'"
bad_program "not in missing rhs"         'emit 1 not in\n'                "Unexpected token"
# Wave 6 syntax errors: coalesce, pipe, power, dict comp, spread,
# 3-arg slice, try/finally, and destructuring for/comprehensions.
bad_program "coalesce missing rhs"       'emit 1 ??\n'                    "Unexpected token"
bad_program "pipe missing rhs"           'emit 1 |>\n'                    "Unexpected token"
bad_program "leading pipe"               'emit |> f\n'                    "Unexpected token"
bad_program "power missing rhs"          'emit 2 **\n'                    "Unexpected token"
bad_program "dict comp missing in"       'emit {k: k for k [1, 2]}\n'     "Expected 'in'"
bad_program "dict comp bad var"          'emit {k: 1 for 1 in [1]}\n'     "Expected identifier after 'for'"
bad_program "dict comp missing rbrace"   'emit {k: k for k in [1]\n'      "Expected '}'"
bad_program "a key in brackets without a value" 'alloc a := 1\nemit {[a]}\n' "Invalid dict key"
bad_program "the second one"              'alloc a := 1\nemit {b: 1, [a]}\n' "Expected ':' but got '}'"
bad_program "two keys in brackets"        'alloc a := 1\nemit {[a, a]: 1}\n' "Expected ']' but got ','"
bad_program "a comma behind a key"        'alloc a := 1\nemit {[a,]: 1}\n' "Expected ']' but got ','"
bad_program "all of a list for a key"     'alloc a := [1]\nemit {[*a]: 1}\n' "Unexpected token '*'"
bad_program "nothing for a key"           'emit {[]: 1}\n'                 "Unexpected token ']'"
bad_program "a list and more for a key"   'emit {["a"] + ["b"]: 1}\n'     "Expected ':' but got '+'"
bad_program "non-comp int dict key"      'emit {1: "a"}\n'                "Invalid dict key"
bad_program "list spread missing expr"   'emit [*]\n'                     "Unexpected token"
bad_program "list spread missing comma"  'emit [*a b]\n'                  "Expected ']'"
bad_program "dict spread missing expr"   'emit {**}\n'                    "Unexpected token"
bad_program "dict spread missing comma"  'emit {**a b: 1}\n'              "Expected '}'"
bad_program "bare try without handler"   'try { emit 1 }\n'               "Expected 'except' or 'finally' after 'try' block"
bad_program "a kind where a name belongs" 'try { emit 1 } except KeyError { emit 2 }\n' "'except KeyError' takes every error and calls it 'KeyError'. For this kind alone write 'except err: KeyError'"
bad_program "an except behind one for all" 'try { emit 1 } except a { emit 2 } except b: KeyError { emit 3 }\n' "Nothing is left for this 'except': the one before it takes every error"
bad_program "an except behind one without a name" 'try { emit 1 } except { emit 2 }\nexcept { emit 3 }\n' "Nothing is left for this 'except'"
bad_program "no kind behind the colon"   'try { emit 1 } except err: { emit 2 }\n' "Expected the name of a kind of error"
bad_program "a kind that is a text"      'try { emit 1 } except err: "KeyError" { emit 2 }\n' "Expected the name of a kind of error"
bad_program "no kind behind the bar"     'try { emit 1 } except err: KeyError | { emit 2 }\n' "Expected the name of a kind of error"
bad_program "raise with words for a kind" 'raise("no good", "x")\n'      "The kind of an error is a name such as 'ValueError'"
bad_program "no part behind the dot"     'try { emit 1 } except err: FileError. { emit 2 }\n' "Expected the name of a kind of error"
bad_program "a part without a group"     'try { emit 1 } except err: .NotFound { emit 2 }\n' "Expected the name of a kind of error"
bad_program "a group where a name belongs" 'try { emit 1 } except FileError.NotFound { emit 2 }\n' "'except FileError' takes every error"
bad_program "raise with a dot at the end" 'raise("FileError.", "x")\n'  "The kind of an error is a name such as 'ValueError'"
bad_program "raise with two dots"        'raise("A..B", "x")\n'         "The kind of an error is a name such as 'ValueError'"
bad_program "raise with a number for a part" 'raise("A.1", "x")\n'      "The kind of an error is a name such as 'ValueError'"
bad_program "raise with a word of the language for a part" 'raise("Door.in", "x")\n' "The kind of an error is a name such as 'ValueError'"
bad_program "raise with an empty kind"   'raise("", "x")\n'             "The kind of an error is a name such as 'ValueError'"
bad_program "lone finally"               'finally { emit 1 }\n'           "Unexpected token"
# Methods for operators
bad_program "a method for no operator"    'class C {\nproc __radd_(o) { return 1 }\nproc __foo__() { return 1 }\n}\n' "There is no operator for a method '__foo__' (such names are for operators) on line 4"
bad_program "a misspelt operator"         'class C { proc __subb__(o) { return 1 } }\n' "There is no operator for a method '__subb__' (did you mean '__sub__'?) on line 2"
bad_program "a constructor as in Python"  'class C { proc __init__(o) { self.o := o } }\n' "(the method that makes an object is called 'init')"
bad_program "an ordering as in Python"    'class C { proc __lt__(o) { return true } }\n' "ask '__cmp__')"
bad_program "an operator without its other side" 'class C { proc __add__() { return 1 } }\n' "'__add__' has to take one argument on line 2"
bad_program "a sign with a parameter"     'class C { proc __neg__(o) { return 1 } }\n' "'__neg__' has to take no arguments on line 2"
bad_program "a store with one parameter"  'class C { proc __setitem__(k) { return 1 } }\n' "'__setitem__' has to take two arguments on line 2"
bad_program "a static operator"           'class C { static proc __add__(a, b) { return 1 } }\n' "'__add__' cannot be static on line 2"

# defer
bad_program "defer at the end of a block" 'proc f(x) { if x { defer emit 1 }\nemit 2 }\n' "Nothing follows this 'defer' in its block, so it would run at once on line 2"
bad_program "defer at the end of a file"  'emit 1\ndefer emit 2\n\n# end\n'   "Nothing follows this 'defer' in its block, so it would run at once on line 3"
bad_program "return out of a defer"       'proc f() { defer { return 1 }\nemit 2 }\n' "'return' cannot lead out of a 'defer'"
bad_program "break out of a defer"        'loop true { defer { if true { break } }\nemit 2 }\n' "'break' cannot lead out of a 'defer'"
bad_program "continue out of a defer"     'for i in 0..2 { defer { continue }\nemit 2 }\n' "'continue' cannot lead out of a 'defer'"
bad_program "return out of a finally"     'proc f() { try { emit 1 } finally { return 1 } }\n' "'return' cannot lead out of a 'finally'"
bad_program "break out of a finally"      'loop true { try { emit 1 } finally { if true { break } } }\n' "'break' cannot lead out of a 'finally'"
bad_program "continue out of a finally"   'for i in 0..2 { try { emit 1 } finally { continue } }\n' "'continue' cannot lead out of a 'finally'"
bad_program "return behind an f-string in a finally" 'proc f() { try { emit 1 } finally { emit f"{1}"\nreturn 1 } }\n' "'return' cannot lead out of a 'finally'"
bad_program "return out of a loop in a finally" 'proc f() { try { emit 1 } finally { for i in 0..2 { return i } } }\n' "'return' cannot lead out of a 'finally'"
bad_program "a deferred alloc"            'defer alloc x := 1\nemit 2\n'     "'alloc' cannot be deferred"
bad_program "a deferred return"           'proc f() { defer return 1\nemit 2 }\n' "'return' cannot be deferred"
bad_program "a deferred defer"            'defer defer emit 1\nemit 2\n'     "'defer' cannot be deferred"
bad_program "a deferred import"           'defer import "x.omg" as x\nemit 2\n' "'import' cannot be deferred"
bad_program "a block that does not end"   'proc f() { defer emit 1\n'         "Unexpected token '<eof>'"
bad_program "return behind a text in a defer" 'proc f(x) { defer { emit f"{x}"\nreturn }\nemit 2 }\n' "'return' cannot lead out of a 'defer'"

# yield
bad_program "yield at the top level"      'yield 1\n'                      "'yield' outside of a proc on line 2"
bad_program "yield in a loop at the top"  'for i in 0..2 {\nyield i }\n'   "'yield' outside of a proc on line 3"
bad_program "yield behind a proc"         'proc f() { yield 1 }\nyield 2\n' "'yield' outside of a proc on line 3"
bad_program "a result in a generator"     'proc f() { yield 1\nreturn 2 }\n' "so 'return' cannot have one on line 3"
bad_program "a result before the yield"   'proc f(x) { if x { return [] }\nyield 1 }\n' "so 'return' cannot have one on line 2"
bad_program "a result behind a text"      'proc f(x) { yield f"{x}"\nreturn x }\n' "so 'return' cannot have one on line 3"
bad_program "yield in init"               'class C { proc init() {\nyield 1 } }\n' "'init' makes an object, so there can be no 'yield' in it on line 3"
bad_program "two values"                  'proc f() { yield 1, 2 }\n'      "Unexpected token ','"
bad_program "dup alloc in finally"       'try { emit 1 } finally { alloc x := 1\nalloc x := 2 }\n' "already declared"
bad_program "dup alloc after finally"    'try { emit 1 } finally { alloc x := 1 }\nalloc x := 2\n' "already declared"
bad_program "alloc in a block, then below it" 'for i in 0..2 { alloc x := 1 }\nalloc x := 2\n' "'x' is already declared at the top level on line 3"
bad_program "alloc, then in a block"     'alloc x := 1\nif 1 in [1] { alloc x := 2 }\n' "already declared"
bad_program "alloc in a block in a block" 'if 1 in [1] { alloc x := 1\nfor i in 0..2 { alloc x := 2 } }\n' "already declared"
bad_program "alloc behind a block with it" 'if 1 in [1] { for i in 0..2 { alloc x := 2 }\nalloc x := 1 }\n' "already declared"
bad_program "an alloc and an import in two blocks" 'if 1 in [1] { alloc f := 1 } else { import "std/str" as f }\n' "already declared"
bad_program "a class and an alloc in two blocks" 'if 1 in [1] { class f {} } else { alloc f := 1 }\n' "already declared"
bad_program "an alloc in a defer and beside it" 'if 1 in [1] { defer { alloc x := 1 }\nalloc x := 2 }\n' "already declared"
bad_program "an alloc in a defer of the file" 'defer { alloc x := 1 }\nalloc x := 2\n' "already declared"
bad_program "an alloc with two types"    'if 1 in [1] { alloc x: Int := 1 } else { alloc x: String := "a" }\n' "'x' cannot be String, it is Int"
bad_program "destr for non-ident"        'for [1, b] in [[1, 2]] {}\n'    "Expected identifier or '[' in destructuring pattern"
bad_program "destr lc non-ident"         'emit [a for [1, a] in [[1, 2]]]\n' "Expected identifier or '[' in destructuring pattern"
bad_program "destr dc non-ident"         'emit {a: 1 for [1, a] in [[1, 2]]}\n' "Expected identifier or '[' in destructuring pattern"
# OOP syntax errors: self, super, class body, duplicates, is/is not.
bad_program "self at top level"          'emit self\n'                          "'self' can only be used inside an instance method"
bad_program "self in plain proc"         'proc f() { return self }\n'           "'self' can only be used inside an instance method"
bad_program "self in static proc"        'class A { static proc f() { return self } }\n' "'self' can only be used inside an instance method"
bad_program "self in static alloc"       'class A { static alloc x := self }\n' "'self' can only be used inside an instance method"
bad_program "reassign self"              'class A { proc f() { self := 1 } }\n' "Cannot reassign 'self'"
bad_program "aug assign self"            'class A { proc f() { self += 1 } }\n' "Cannot reassign 'self'"
bad_program "super at top level"         'emit super.f()\n'                     "'super' can only be used inside an instance method"
bad_program "super without extends"      'class A { proc f() { return super.f() } }\n' "'super' can only be used in a class that extends a parent class"
bad_program "super in static proc"       'class A {}\nclass B extends A { static proc f() { return super.f() } }\n' "'super' can only be used inside an instance method"
bad_program "bare super"                 'class A {}\nclass B extends A { proc f() { return super } }\n' "Expected '.' after 'super'"
bad_program "super attr without call"    'class A {}\nclass B extends A { proc f() { return super.f } }\n' "Expected '(' after 'super.f'"
bad_program "duplicate class method"     'class A { proc f() {}\nproc f() {} }\n' "Duplicate method 'f'"
bad_program "duplicate class field"      'class A { alloc x := 1\nalloc x := 2 }\n' "Duplicate field 'x'"
bad_program "duplicate static method"    'class A { static proc f() {}\nstatic proc f() {} }\n' "Duplicate static method 'f'"
bad_program "duplicate static field"     'class A { static alloc x := 1\nstatic alloc x := 2 }\n' "Duplicate static field 'x'"
bad_program "duplicate class member"     'class A { alloc x := 1\nproc x() {} }\n' "Duplicate member 'x'"
bad_program "duplicate top-level class"  'class A {}\nclass A {}\n'             "already declared"
bad_program "duplicate top-level proc"   'proc f() { return 1 }\nproc f() { return 2 }\n' "already declared"
bad_program "a proc in both branches"    'if 1 in [1] { proc f() { return 1 } } else { proc f() { return 2 } }\n' "already declared"
bad_program "a proc again in a block"    'proc f() { return 1 }\nfor i in 0..2 { proc f() { return 2 } }\n' "already declared"
printf ';;;omg\nproc f() { return 1 }\n' > "$TMPDIR_TEST/part.omg"
bad_program "an alloc, then a proc"      'alloc f := 1\nproc f() { return 1 }\n' "already declared"
bad_program "a proc, then an alloc"      'proc f() { return 1 }\nif 1 in [1] { alloc [a, [f, b]] := [1, [2, 3]] }\n' "already declared"
bad_program "a proc, then a class"       'proc f() { return 1 }\nclass f {}\n'  "already declared"
bad_program "an import, then a proc"     'import "part.omg" as f\nproc f() { return 1 }\n' "already declared"
bad_program "a proc, then an import"     'proc f() { return 1 }\nimport "part.omg" as f\n' "already declared"
bad_program "two imports of one name"    'if 1 in [1] { import "part.omg" as f } else { import "part.omg" as f }\n' "already declared"
bad_program "invalid stmt in class body" 'class A { emit 1 }\n'                 "Only 'alloc', 'proc', and 'static' declarations are allowed in a class body"
bad_program "bad static in class body"   'class A { static emit 1 }\n'          "Expected 'alloc' or 'proc' after 'static' in class body"
bad_program "a type that is not there"   'proc f(x: ) { return x }\n'          "Expected a type"
bad_program "a type for a result"        'proc f(x): { return x }\n'           "Expected a type"
bad_program "a type from elsewhere"      'proc f(x: string) { return x }\n'     "It is called 'String'"
bad_program "another one, for bytes"     'proc f(x: bytes) { return x }\n'      "It is called 'Bytes'"
bad_program "a field without its type"   'class A { alloc n: }\n'               "Expected a type"
bad_program "a field with neither"       'class A { alloc n }\n'                "Expected ':='"
bad_program "a field's type from elsewhere" 'class A { static alloc n: int }\n' "It is called 'Int'"
bad_program "two fields with types"      'class A { alloc n: Int  alloc n: Int }\n' "Duplicate field 'n' in class 'A'"
bad_program "a list type left open"      'alloc x: [Int := []\n'                "Expected"
bad_program "a type with the name of a kind" 'type Int := String\n'               "'Int' is a kind of value already"
bad_program "a type and a class"         'class A {}\ntype A := Int\n'           "'A' is already declared at the top level on line 3"
bad_program "two types of one name"      'type A := Int\ntype A := String\n'     "'A' is already declared at the top level on line 3"
bad_program "a type in a proc"           'proc f() {\n  type A := Int\n}\n'      "A type is declared at the top level of a file on line 3"
bad_program "a type for a value"         'type A := Int\nemit A\n'               "'A' is a type, not a value on line 3"
bad_program "a type that is called"      'type A := Int\nemit A("5")\n'          "'A' is a type, not a value on line 3"
bad_program "a type that is stored into" 'type A := Int\nA := 5\n'               "'A' is a type, not a value on line 3"
bad_program "a type made of itself"      'type A := B | Int\ntype B := A?\n'     "the type 'A' is made of itself"
bad_program "a type of the wrong name in another" 'type A := [int]\n'            "There is no type 'int'. It is called 'Int'"
bad_program "a type on the next line"    'type A :=\n  Int\n'                    "Expected a type on line 2"
bad_program "two results of a proc type" 'alloc f: proc(): Int | String := 5\n'  "Brackets have to say what '|' belongs to"
bad_program "a proc type without a result" 'alloc f: proc(Int): := 5\n'          "Expected a type"
bad_program "a proc type left open"      'alloc f: proc(Int := 5\n'              "Expected ')'"
bad_program "a type for _"               'alloc [_: Int, a] := [1, 2]\n'         "'_' keeps nothing here, so it has no type"
bad_program "types where nothing is declared" 'alloc a := 1\n[a: Int] := [2]\n' "'a' has its type where it is declared"
bad_program "two types in one pattern"   'alloc [a: Int, a: Int] := [1, 2]\n'    "'a' has a type already"
bad_program "two loops, two types"       'proc f() {\n  for x: Int in [] {}\n  for x: String in [] {}\n}\n' "'x' cannot be String, it is Int on line 3"
bad_program "a class behind a variable"  'class D {}\ntype P := D | Int\nproc f(D, x: P) { return x }\n' "'D' is a variable here"
bad_program "an interface in a proc"     'proc f() {\n  interface A { alloc x: Int }\n}\n' "An interface is declared at the top level of a file on line 3"
bad_program "an interface without a name" 'interface { alloc x: Int }\n'         "Unexpected token"
bad_program "an interface with a kind's name" 'interface Int { alloc x: Int }\n' "'Int' is a kind of value already"
bad_program "a field without a type in an interface" 'interface A { alloc x := 5 }\n' "A field of an interface needs a type"
bad_program "a value in an interface"    'interface A { alloc x: Int := 5 }\n'  "A field of an interface has no value"
bad_program "a body in an interface"     'interface A { proc f() { } }\n'       "A proc of an interface has no body"
bad_program "a name alone in an interface" 'interface A { x: Int }\n'           "An interface has only fields"
bad_program "a name twice in an interface" 'interface A { alloc x: Int  proc x() }\n' "Duplicate name 'x' in interface 'A'"
bad_program "an interface left open"     'interface A { alloc x: Int\n'         "Expected '}'"
bad_program "an interface above that is a class" 'class C {}\ninterface A extends C { }\nemit 5 is A\n' "'C' is not an interface"
bad_program "an interface above itself"  'interface A extends B { }\ninterface B extends A { }\nemit 5 is A\n' "extends itself"
bad_program "a class below an interface" 'interface A { }\nclass C extends A { }\n' "'A' is an interface. A class does not name those that it fits"
bad_program "an interface that is called" 'interface A { }\nemit A()\n'         "'A' is a type, not a value on line 3"
bad_program "two type parameters, one name" 'proc f<T, T>(x: T) {}\n'             "There is a type parameter 'T' already"
bad_program "a type parameter with a kind's name" 'proc f<Int>(x: Int) {}\n'      "'Int' is a kind of value already"
bad_program "a type parameter hides another" 'class A<T> { proc m<T>(x: T) {} }\n' "There is a type parameter 'T' already"
bad_program "no type parameter in the <>" 'proc f<>(x) {}\n'                     "Expected the name of a type parameter"
bad_program "type parameters left open"  'proc f<T(x: T) {}\n'                    "Expected '>' but got '('"
bad_program "one > too many"             'proc f<T: [Int]>>(x: T) {}\n'           "Expected '(' but got '>>'"
bad_program "types left open"            'class S<T> {}\nalloc x: S<S<Int> := 1\n' "Expected '>' but got ':='"
bad_program "a type parameter that speaks of a later one" 'proc f<T: [U], U>(x: T) {}\n' "'U' stands behind 'T'"
bad_program "a type parameter made of itself" 'proc f<T: T?>(x: T) {}\n'          "the type 'T' is made of itself"
bad_program "a type of an object at what is static" 'class A<T> { static proc m(x: T) {} }\n' "'T' belongs to the objects of 'A', and what is static has none"
bad_program "a static field with one"    'class A<T> { static alloc all: [T] := [] }\n' "'T' belongs to the objects of 'A'"
bad_program "types for a type parameter" 'proc f<T>(x: T<Int>) {}\n'              "'T' takes no types"
bad_program "types for a kind of value"  'alloc x: Int<Int> := 1\n'               "'Int' takes no types"
bad_program "types for List"             'alloc x: List<Int> := [1]\n'            "'List' takes no types. A list of Int is [Int]"
bad_program "types for Dict"             'alloc x: Dict<Int> := {}\n'             "'Dict' takes no types. A dict whose values are Int is {Int}"
bad_program "types for a class without parameters" 'class S { }\nalloc x: S<Int> := S()\n' "'S' takes no types, not 1 on line 3"
bad_program "too many types"             'class S<T> { }\nalloc x: S<Int, Int> := S()\n' "'S' takes one type, not 2 on line 3"
bad_program "too many types for a generator" 'proc f(): Generator<Int, Int> { yield 1 }\n' "'Generator' takes one type, not 2 on line 2"
bad_program "too few types"              'type P<A, B> := [A | B]\nproc f(x: {P<Int>}) {}\n' "'P' takes 2 types, not 1 on line 3"
bad_program "too few types for a parent" 'class P<A, B> { }\nclass Q extends P<Int> { }\n' "'P' takes 2 types, not 1 on line 3"
bad_program "types behind is"            'class S<T> { }\nemit S() is S<Int>\n'   "so 'is' takes the name alone"
bad_program "types behind is, in a block" 'class S<T> { }\nproc f(x) { return x is S<Int> }\n' "so 'is' takes the name alone"
bad_program "types that are a value"     'class S<T> { }\nalloc x := S<Int>\n'    "types in '< >' stand only where a type does. A call is written without them: 'S()'"
bad_program "types in a call"            'class S<T> { }\nalloc x := S<S<Int>>()\n' "A call is written without them: 'S()'"
bad_program "a type made of itself in the <>" 'type A<T> := T?\ntype B := A<B>\n' "the type 'B' is made of itself"
bad_program "type parameters without a name" 'alloc f := proc<T>(x: T) {}\n'      "Expected '(' but got '<'"
bad_program "a wrong name behind is"     'emit 1 is int\n'                      "There is no type 'int'. It is called 'Int'"
bad_program "two types behind is"        'emit 1 is Int | String\n'             "Behind 'is' stands one name"
bad_program "a list type behind is"      'emit [1] is [Int]\n'                  "Behind 'is' stands one name"
bad_program "is missing rhs"             'emit 1 is\n'                          "Unexpected token"
bad_program "is not missing rhs"         'emit 1 is not\n'                      "Unexpected token"
# Expressions over several lines: what is missing is missing in its line.
bad_program "a statement behind an operator" 'alloc x := 1 +\nemit x\n'         "Unexpected token 'newline' on line 2"
bad_program "a block ends behind an operator" 'proc f() {\n  return 1 and\n}\n' "Unexpected token 'newline' on line 3"
bad_program "a parenthesis left open"    'alloc x := (1 + 2\nemit x\n'         "Expected ')' but got 'newline' on line 2"
bad_program "one left open, in a block"  'proc f() {\n  return (1\n}\nemit 1\n' "Expected ')' but got 'newline' on line 3"
bad_program "one left open, in a list"   'alloc y := [1, (2\n + 3]\n'          "Expected ')' but got 'newline' on line 2"
bad_program "two values in parentheses"  'emit (1\n 2)\n'                      "Expected ')' but got 'number' on line 3"
bad_program "no default value after one"  'proc f(a := 1, b) {}\n'                  "'b' needs a default value too"
bad_program "a default from a later one"  'proc f(a := b, b := 1) {}\nemit f()\n'    "a default value cannot use 'b'"
bad_program "from a later one, in a proc" 'proc f(a := proc() { return b }, b := 1) {}\nemit 1\n' "a default value cannot use 'b'"
bad_program "from itself, not one outside" 'proc g(b) {\n    return proc(a, b := b + 1) { return b }\n}\nemit g(1)(1)\n' "a default value cannot use 'b'"
bad_program "from a later one, one outside" 'proc g(b) {\n    proc f(a := b, b := 1) { return a }\n    return f()\n}\nemit g(1)\n' "a default value cannot use 'b'"
bad_program "a call with too few, defaults" 'proc f(a, b := 1) {}\nf()\n'            "expects 1 to 2 arguments, got 0 on line 3"
# Arguments with names (ADR 86): where what is called is known, before the program runs, also in what never runs.
bad_program "a name that nothing has"     'proc f(width) {}\nf(widht: 1)\n'              "'f' has no parameter 'widht' (did you mean 'width'?) on line 3"
bad_program "a name in a proc of its own" 'proc f(a) {}\nproc g() {\nf(b: 2) }\n'     "'f' has no parameter 'b' on line 4"
bad_program "a name twice"                'proc f(a) {}\nf(a: 1, a: 2)\n'                "'a' gets two values on line 3"
bad_program "by its place and its name"   'proc f(a, b) {}\nf(1, a: 2)\n'               "'f' gets two values for 'a', the first one by its place on line 3"
bad_program "a parameter without a value" 'proc f(a, b := 1) {}\nf(b: 2)\n'             "'f' gets no value for 'a' on line 3"
bad_program "a value behind the names"    'proc f(a, b) {}\nf(b: 1, 2)\n'               "An argument without a name stands before those with one on line 3"
bad_program "a name for the proc alone"   'proc f(_a) {}\nf(_a: 1)\n'                   "'_a' is a name that no caller can use, as it begins with '_' on line 3"
bad_program "a name for a class"          'if false { P(z: 1) }\nclass P { proc init(x) {} }\n' "'P' has no parameter 'z' on line 2"
bad_program "a value missing for a class" 'class P { proc init(x, y := 1) {} }\nP(y: 1)\n' "'P' gets no value for 'x' on line 3"
bad_program "a name for the class above"  'class P { proc init(x) {} }\nclass Q extends P { proc init() { super.init(y: 1) } }\n' "'super.init' has no parameter 'y' on line 3"
bad_program "a name for a builtin"        'emit 1\nemit length(x: "a")\n'               "'length' is built in and takes its arguments by their place, not by the name 'x' on line 3"
bad_program "a name for raise"            'raise(message: "a")\n'                       "'raise' is built in and takes its arguments by their place"
bad_program "a name in another file"      'import "std/str" as str\nemit str.trim(text: "a")\n' "'str.trim' has no parameter 'text' on line 3"
bad_program "a name above the import"     'proc f() { return str.trim(text: "a") }\nimport "std/str" as str\nemit f()\n' "'str.trim' has no parameter 'text' on line 2"
bad_program "a name without a value"      'proc f(a) {}\nf(a: )\n'                      "Unexpected token ')' on line 3"
bad_program "a name behind a pipe"        'proc f(a, b := 1) {}\nemit 1 |> f(a: 2)\n'         "'f' gets two values for 'a'"
bad_program "a call with too many, defaults" 'proc f(a, b := 1) {}\nf(1, 2, 3)\n'    "expects 1 to 2 arguments, got 3 on line 3"
bad_program "a list over lines, no comma" 'emit [1\n 2]\n'                     "Expected ']'"

# What is shown: every error with its line and a marker, whatever the
# command, and after an error the next ones.
section "Syntax: where the error is"

shown() {
    local name="$1" body="$2" want="$3" out
    printf "$body" > "$TMPDIR_TEST/shown.omg"
    out=$("$OMG_NATIVE" --check "$TMPDIR_TEST/shown.omg" 2>&1 | tr -d '\r' | sed 's/ in [^ ]*shown\.omg$/ in FILE/')
    assert_eq "$name" "$want" "$out"
}

shown "a marker under the token" 'emit 1\nalloc xs := [1, two three]\n' \
"SyntaxError: Expected ']' but got 'identifier' on line 2 in FILE
  2:21 | alloc xs := [1, two three]
       |                     ^^^^^"
shown "columns are characters, a tab is four wide" '\tif "caf\xc3\xa9" { x ) }\n' \
"SyntaxError: Unexpected token ')' on line 1 in FILE
  1:16 |     if \"café\" { x ) }
       |                   ^"
shown "several errors, and a hint for each" \
'x = 1\nproc f(a) {\n    return a +\n}\nif !f(1) {\n    emit 2\n}\nalloc in := 3\nemit "fine"\nemit 0x\n' \
"SyntaxError: Unexpected character '=' on line 1 in FILE
  1:3 | x = 1
      |   ^
  hint: ':=' gives a variable a value, '==' compares
SyntaxError: Unexpected token 'newline' on line 3 in FILE
  3:15 |     return a +
       |               ^
SyntaxError: Unexpected character '!' on line 5 in FILE
  5:4 | if !f(1) {
      |    ^
  hint: it is written 'not'
SyntaxError: Expected identifier after 'alloc' on line 8 in FILE
  8:7 | alloc in := 3
      |       ^^
  hint: 'in' is a word of the language and cannot be a name
SyntaxError: Empty hex literal on line 10 in FILE
  10:6 | emit 0x
       |      ^"
shown "what is right behind an error, defer too" \
'defer { x ) }\ndefer { emit 1 }\ndefer emit 2\nalloc y := ]\nemit 3\n' \
"SyntaxError: Unexpected token ')' on line 1 in FILE
  1:11 | defer { x ) }
       |           ^
SyntaxError: Unexpected token ']' on line 4 in FILE
  4:12 | alloc y := ]
       |            ^"
shown "the bracket that is not closed" \
'proc f(x) {\n    if x {\n        emit x\n}\nproc g() {\n    return 1\n}\n' \
"SyntaxError: Unexpected token '<eof>' on line 8 in FILE
  2:10 |     if x {
       |          ^ this is not closed"
shown "the parenthesis that is not closed" 'alloc x := (1 +\n    2\nemit x\n' \
"SyntaxError: Expected ')' but got 'newline' on line 2 in FILE
  2:6  |     2
       |      ^
  1:12 | alloc x := (1 +
       |            ^ this is not closed"
shown "the string that is not closed" 'emit "one\nemit "two"\n' \
"SyntaxError: Unterminated string starting on line 2 in FILE
  2:10 | emit \"two\"
       |          ^
  1:6  | emit \"one
       |      ^^^^ does this one lack its closing quote?"
shown "inside of an f-string" 'emit f"a {f"{1 +}"} b"\n' \
"SyntaxError: Unexpected token '<eof>' on line 1 in FILE
  1:17 | emit f\"a {f\"{1 +}\"} b\"
       |                 ^
  hint: between { and } stands one whole value; a brace itself is written {{"
shown "a name the compiler finds later" 'alloc count := 1\nproc f(a) { return a }\nalloc count := f(1, 2)\n' \
"SyntaxError: 'count' is already declared at the top level on line 3 in FILE
  3:7 | alloc count := f(1, 2)
      |       ^^^^^
  1:7 | alloc count := 1
      |       ^^^^^ it is declared here first"
shown "one of three allocs is in the way" 'if 1 in [1] { alloc x := 1 }\nif 1 in [1] {\n    alloc x := 2\n    if 1 in [1] { alloc x := 3 }\n}\n' \
"SyntaxError: 'x' is already declared at the top level on line 4 in FILE
  4:25 |     if 1 in [1] { alloc x := 3 }
       |                         ^
  3:11 |     alloc x := 2
       |           ^ it is declared here first"
shown "a proc in both branches" 'proc f(a: {Int}): {Int} { alloc sep := 1 return a }\nif f({}) == {} {\n    proc sep() { return 1 }\n} else { proc sep() { return sep() } }\n' \
"SyntaxError: 'sep' is already declared at the top level on line 4 in FILE
  4:15 | } else { proc sep() { return sep() } }
       |               ^^^
  3:10 |     proc sep() { return 1 }
       |          ^^^ it is declared here first"
shown "an import of the name" 'import "part.omg" as f\nalloc f := 1\n' \
"SyntaxError: 'f' is already declared at the top level on line 2 in FILE
  2:7  | alloc f := 1
       |       ^
  1:22 | import \"part.omg\" as f
       |                      ^ it is declared here first"
# An import that cannot be read says which one it is.
mkdir -p "$TMPDIR_TEST/folder"
shown "an import with an empty path" 'import "part.omg" as a import "" as b\n' \
"ModuleImportError: the path of an import is empty on line 1 in FILE
  1:31 | import \"part.omg\" as a import \"\" as b
       |                               ^^"
shown "a file that is not there" 'proc f() {\n    import "folder/part.omg" as a\n}\n' \
"ModuleImportError: cannot import 'folder/part.omg': there is no '$TMPDIR_TEST/folder/part.omg' on line 2 in FILE
  2:12 |     import \"folder/part.omg\" as a
       |            ^^^^^^^^^^^^^^^^^"
shown "a folder is no file" 'import "folder" as a\n' \
"ModuleImportError: cannot import 'folder': '$TMPDIR_TEST/folder' is a directory on line 1 in FILE
  1:8 | import \"folder\" as a
      |        ^^^^^^^^"
shown "a library that is not there" 'emit 1\nimport "std/nothing" as a\n' \
"ModuleImportError: cannot import 'std/nothing': there is no '$TMPDIR_TEST/std/nothing.omg', and no such file in the standard library on line 2 in FILE
  2:8 | import \"std/nothing\" as a
      |        ^^^^^^^^^^^^^"
shown "a file that imports itself" 'import "shown.omg" as a\n' \
"ModuleImportError: recursive import of '$TMPDIR_TEST/shown.omg' on line 1 in FILE
  1:8 | import \"shown.omg\" as a
      |        ^^^^^^^^^^^"
# Which line it is, behind texts that go on in the next one.
shown "a backslash before the end of a line" 'alloc a := "x\\\ny"\nemit f"{ "\\\n" }\\\n{f"\\\n"}"\nemit 1 )\n' \
"SyntaxError: Unexpected token ')' on line 7 in FILE
  7:8 | emit 1 )
      |        ^"
shown "a width in two lines" 'emit f"{1:>{2)\n}}"\n' \
"SyntaxError: Unexpected token ')' on line 1 in FILE
  1:14 | emit f\"{1:>{2)
       |              ^"
shown "digits behind a width in two lines" 'emit f"{1.5:{\n2}.{\n3)}}"\n' \
"SyntaxError: Unexpected token ')' on line 3 in FILE
  3:2 | 3)}}\"
      |  ^"
# The compiler leaves out what never runs, and it has to be right all the same.
shown "continue in a branch that never runs" 'if true { emit 1 } else { continue }\n' \
"SyntaxError: 'continue' outside of loop on line 1 in FILE
  1:27 | if true { emit 1 } else { continue }
       |                           ^^^^^^^^"
shown "a proc in a loop is outside of it" 'loop true {\n    alloc f := proc() { break }\n    break\n}\n' \
"SyntaxError: 'break' outside of loop on line 2 in FILE
  2:25 |     alloc f := proc() { break }
       |                         ^^^^^"
shown "a type in a list has a wrong name" 'proc f(a: {[string]}) { return a }\n' \
"SyntaxError: There is no type 'string'. It is called 'String' on line 1 in FILE
  1:13 | proc f(a: {[string]}) { return a }
       |             ^^^^^^"
shown "what a proc gives, with an arrow" 'proc f(g: proc(Int) -> Int) { return g(1) }\nproc h() -> Int { return 1 }\n' \
"SyntaxError: Expected ')' but got '-' on line 1 in FILE
  1:21 | proc f(g: proc(Int) -> Int) { return g(1) }
       |                     ^
  hint: what a proc gives stands behind a colon: 'proc(x: Int): Int'
SyntaxError: Expected '{' but got '-' on line 2 in FILE
  2:10 | proc h() -> Int { return 1 }
       |          ^
  hint: what a proc gives stands behind a colon: 'proc(x: Int): Int'"
shown "a value for what cannot have one" 'alloc xs := [1]\nxs[0:1] := [2]\nlength(xs) += 1\n' \
"SyntaxError: Unexpected token ':=' on line 2 in FILE
  2:9 | xs[0:1] := [2]
      |         ^^
  hint: only a name, a field or an item can get a value: 'x', 'x.name', 'x[i]'
SyntaxError: Unexpected token '+=' on line 3 in FILE
  3:12 | length(xs) += 1
       |            ^^
  hint: only a name, a field or an item can get a value: 'x', 'x.name', 'x[i]'"
shown "a type from another language" 'typedef Id = Int\n' \
"SyntaxError: Unexpected character '=' on line 1 in FILE
  1:12 | typedef Id = Int
       |            ^
  hint: a type gets a name with 'type Name := Int | String'"
shown "words of other languages" 'while true {\n    emit 1\n}\nfunction f(x) {\n}\nretrun 5\n' \
"SyntaxError: Unexpected token 'true' on line 1 in FILE
  1:7 | while true {
      |       ^^^^
  hint: a loop is written 'loop CONDITION { ... }'
SyntaxError: Unexpected token '{' on line 4 in FILE
  4:15 | function f(x) {
       |               ^
  hint: a function is written 'proc name(a, b) { ... }'
SyntaxError: Unexpected token 'number' on line 6 in FILE
  6:8 | retrun 5
      |        ^
  hint: did you mean 'return'?"
shown "a long line is cut" "emit \"$(printf '%0120d' 0)\" 5 )\n" \
"SyntaxError: Unexpected token 'number' on line 1 in FILE
  1:129 | ... $(printf '%048d' 0)\" 5 )
        |                                                       ^"
printf 'emit 1 )\n%.0s' $(seq 13) > "$TMPDIR_TEST/shown.omg"
assert_eq "not more than ten" "10 and 3 more" \
    "$("$OMG_NATIVE" "$TMPDIR_TEST/shown.omg" 2>&1 | tr -d '\r' | awk '/^SyntaxError/ { n++ } END { print n, $0 }')"
printf 'emit 1 +\n' > "$TMPDIR_TEST/shown_module.omg"
printf 'import "shown_module.omg" as m\nemit 2\n' > "$TMPDIR_TEST/shown.omg"
assert_eq "an error in a module shows the module's line" "  1:9 | emit 1 +" \
    "$("$OMG_NATIVE" "$TMPDIR_TEST/shown.omg" 2>&1 | tr -d '\r' | sed -n 2p)"
assert_eq "an error in --eval" "  1:10 | emit 1 + )" \
    "$("$OMG_NATIVE" --eval 'emit 1 + )' 2>&1 | tr -d '\r' | sed -n 2p)"
assert_eq "an error in the REPL" "  hint: ':=' gives a variable a value, '==' compares" \
    "$(printf 'x = 1\n' | "$OMG_NATIVE" 2>&1 | tr -d '\r' | grep hint)"

section "Syntax: a byte order mark"

# Some editors on Windows put one in front of every text.
marked="$TMPDIR_TEST/marked.omg"
printf '\357\273\277;;;omg\nemit "one"\n' > "$marked"
assert_stdout "in front of the first line" "one" "$OMG_NATIVE" "$marked"
assert_stdout "on the interpreter" "one" "$OMG_NATIVE" --vm "$marked"
"$OMG_NATIVE" --fmt "$marked" > /dev/null 2>&1
assert_stdout "after omg --fmt" "one" "$OMG_NATIVE" "$marked"
printf '\357\273\277emit "one" 2\n' > "$marked"
assert_eq "columns are counted without it" "  1:12" "$("$OMG_NATIVE" "$marked" 2>&1 | sed -n '2s/ |.*//p')"
printf 'emit "\357\273\277" == "\\u{FEFF}"\nemit 1 \357\273\277\n' > "$marked"
assert_eq "anywhere else it is a character like others" "SyntaxError: Unexpected character" \
    "$("$OMG_NATIVE" "$marked" 2>&1 | head -1 | cut -c1-33)"

# Before a module, in the line of an error that has names in it, and what PowerShell writes.
printf '\xef\xbb\xbf;;;omg\nproc f() { return 7 }\n' > "$TMPDIR_TEST/begin_module.omg"
printf '\xef\xbb\xbfimport "begin_module.omg" as m\nemit m.f()\n' > "$TMPDIR_TEST/begin.omg"
printf '\xef\xbb\xbfemit nam\n' > "$TMPDIR_TEST/begin_name.omg"
printf '\xff\xfe;\0;\0;\0' > "$TMPDIR_TEST/begin_utf16.omg"
assert_eq "before a module and an unknown name, and a file in UTF-16" "7
7
  1:6 | emit nam
      |      ^^^
  hint: this file is in UTF-16; save it as UTF-8" \
    "$({ "$OMG_NATIVE" "$TMPDIR_TEST/begin.omg"; "$OMG_NATIVE" --vm "$TMPDIR_TEST/begin.omg"
        "$OMG_NATIVE" "$TMPDIR_TEST/begin_name.omg" 2>&1 | sed -n 2,3p
        "$OMG_NATIVE" "$TMPDIR_TEST/begin_utf16.omg" 2>&1 | sed -n '/hint/p'; } | LC_ALL=C tr -d '\r\357\273\277')"

# Only UTF-8 is a program, also in texts and comments, and in modules.
printf '# all of it: \xc3\xbc \xe2\x82\xac \xf0\x9f\x98\x80 \xef\xbf\xbf \xf4\x8f\xbf\xbf \xe0\xa0\x80\nemit "\xc3\xbc" == "\\u{FC}"\n' > "$TMPDIR_TEST/enc_good.omg"
printf 'proc f() {\n    return "f\xfcnf"\n}\n' > "$TMPDIR_TEST/enc_module.omg"
printf 'import "enc_module.omg" as m\nemit m.f()\n' > "$TMPDIR_TEST/enc_import.omg"
printf 'emit 1\n# gr\xfcn\n' > "$TMPDIR_TEST/enc_comment.omg"
# Half a letter, one that is longer than it has to be, half of a pair of UTF-16, too large.
n=0
for bytes in '\xe2\x82' '\xc0\xaf' '\xe0\x80\xaf' '\xed\xa0\x80' '\xf4\x90\x80\x80' '\xf8\x88\x80\x80\x80' '\x80'; do
    n=$((n + 1)); printf "emit \"$bytes\"\n" > "$TMPDIR_TEST/enc_bad$n.omg"
done
assert_stdout "all that is UTF-8 is a program" "true" "$OMG_NATIVE" "$TMPDIR_TEST/enc_good.omg"
assert_eq "a file in another encoding is no program" "SyntaxError: The text is not in UTF-8 on line 2
  hint: in Windows-1252 this is 'ü'; save the file as UTF-8
SyntaxError: The text is not in UTF-8 on line 2
  hint: in Windows-1252 this is 'ü'; save the file as UTF-8
1 1 1 1 1 1 1" "$(for one in import comment; do
        "$OMG_NATIVE" "$TMPDIR_TEST/enc_$one.omg" 2>&1 | tr -d '\r' | LC_ALL=C sed -n 's/ in [^ ]*enc_.*//; /Error\|hint/p'
    done
    echo $(for k in 1 2 3 4 5 6 7; do "$OMG_NATIVE" "$TMPDIR_TEST/enc_bad$k.omg" 2>&1 | LC_ALL=C grep -c 'is not in UTF-8 on line 1'; done))"

section "Syntax: hints for people who know another language"

# In tests/fixtures/hints.txt what they write, and below it what they are told: behind
# "hint:", or in parentheses behind a name that there is not.
while IFS= read -r written && IFS= read -r told; do
    printf ';;;omg\n%b\n' "$written" > "$TMPDIR_TEST/hint.omg"
    said=$("$OMG_NATIVE" "$TMPDIR_TEST/hint.omg" 2>&1 | tr -d '\r' |
        sed -n -e 's/^  hint: \(.*\)$/    \1/p' -e 's/^UndefinedIdentError: [a-zA-Z0-9._]* (\(.*\)) on line .*$/    \1/p' \
            -e 's/^ModuleImportError: .* (\(.*\)) on line .*$/    \1/p' | head -n 1)
    printf '%s\n%s\n' "$written" "$said"
done < tests/fixtures/hints.txt > "$TMPDIR_TEST/hints.txt"
assert_eq "each says how it is written here" "" "$(diff tests/fixtures/hints.txt "$TMPDIR_TEST/hints.txt")"

# What other languages have as a method of a value: the interpreter says of each what machine code does.
hints_vm='import "src/vm.omg" as vm
for name, ways in {LIST: vm.VM_LIST_WAYS, TEXT: vm.VM_TEXT_WAYS, DICT: vm.VM_DICT_WAYS, NUMBER: vm.VM_NUMBER_WAYS} {
    for method, how in ways { emit f"{name} {method}={how}" }
}'
hints_ways=$(for name in LIST TEXT DICT NUMBER; do
    sed -n "s/^alloc ${name}_WAYS := \"\(.*\)\"\$/\1/p" src/runtime/x64/core.omg | tr ';' '\n' | sed -e '/^$/d' -e "s/^/$name /" -e 's/\\"/"/g'
done)
assert_eq "methods of other languages: the interpreter and machine code say the same" "$hints_ways" \
    "$("$OMG_NATIVE" -e "$hints_vm" 2>&1 | tr -d '\r')"
assert_contains "and they are said" "a List has no field or method 'forEach' (it is written for x in xs { ... })" \
    "$("$OMG_NATIVE" -e '[1].forEach(length)' 2>&1)"

# What all of these say of the library is there.
hints_std=$({ sed -n '/^alloc CC_IN_STD := /,/^})/p' src/compiler.omg | grep -o '"[a-z]*\.[a-z_]*"' | tr -d '"'
    sed -n '/^alloc CC_OTHER_MEMBERS := /,/^})/p' src/compiler.omg | grep -oE '\b(json|csv|random|time|math|str|list|dict|regex|files|path|process|crypto|bytes)\.[a-z0-9_]+' 
    printf '%s\n' "$hints_ways" | sed -n 's/^.*=\([a-z]*\.[a-z_]*\)(.*, from std\/[a-z]*$/\1/p'; } | sort -u)
assert_eq "the library has what the hints say" "" "$(for one in ${hints_std:-none.at_all}; do
    grep -qE "^(proc|class) ${one#*.}\\b" "std/${one%%.*}.omg" || echo "$one"
done)"
# And no name is said to be missing that is there.
assert_eq "the library does not have what they say is called otherwise" "" "$("$OMG_NATIVE" -e 'import "src/compiler.omg" as cc
for file, names in cc.CC_OTHER_MEMBERS {
    alloc text := "\n" + read_file("std/" + file + ".omg")
    for name in names { for before in ["\nproc ", "\nalloc ", "\nclass "] { for after in ["(", " "] { if str_find(text, before + name + after) >= 0 { emit file + "." + name } } } }
}
for name, one in cc.CC_OTHER_MODULES { if name in cc.CC_STD or one not in cc.CC_STD { emit name } }' 2>&1)"

section "Names that nothing declares"

# The program does not begin, whatever runs or builds it, and all of them are shown.
names() {
    local name="$1" body="$2" want="$3" out way rc
    printf "$body" > "$TMPDIR_TEST/names.omg"
    for way in "" --vm "--build names" "--compile names"; do
        out=$(cd "$TMPDIR_TEST" && "$OMG_NATIVE" ${way%% *} names.omg ${way#"${way%% *}"} 2>&1); rc=$?
        out=$(tr -d '\r' <<< "$out" | sed -e 's/ in [^ ]*names\.omg$/ in FILE/' -e 's/ in [^ ]*names_module\.omg$/ in MODULE/')
        [ "$rc" = 1 ] || out="$out
exit $rc"
        [ "$out" = "$want" ] || break
    done
    assert_eq "$name${rc:+ (${way:-omg names.omg})}" "$want" "$out"
}

names "read, called and given a value" 'alloc total := 1\nif total == 2 {\n    emit totel\n    lengh("a")\n    result := 3\n}\n' \
"UndefinedIdentError: totel (did you mean 'total'?) on line 3 in FILE
  3:10 |     emit totel
       |          ^^^^^
UndefinedIdentError: lengh (did you mean 'length'?) on line 4 in FILE
  4:5 |     lengh(\"a\")
      |     ^^^^^
UndefinedIdentError: result (a new variable is made with alloc result := ...) on line 5 in FILE
  5:5 |     result := 3
      |     ^^^^^^"
names "each name once in a file" 'emit [zz, zz]\nemit zz\nproc f() { return zz + zz }\n' \
"UndefinedIdentError: zz on line 1 in FILE
  1:7 | emit [zz, zz]
      |       ^^ and on 2 more lines"
names "in what is never compiled" 'if false { emit gone_a }\nif true { emit 1 } elif gone_b { emit gone_c } else { emit gone_d }\nemit true ? 1 : gone_e\nemit false and gone_f\n' \
"UndefinedIdentError: gone_a on line 1 in FILE
  1:17 | if false { emit gone_a }
       |                 ^^^^^^
UndefinedIdentError: gone_b on line 2 in FILE
  2:25 | if true { emit 1 } elif gone_b { emit gone_c } else { emit gone_d }
       |                         ^^^^^^
UndefinedIdentError: gone_c on line 2 in FILE
  2:39 | if true { emit 1 } elif gone_b { emit gone_c } else { emit gone_d }
       |                                       ^^^^^^
UndefinedIdentError: gone_d on line 2 in FILE
  2:60 | if true { emit 1 } elif gone_b { emit gone_c } else { emit gone_d }
       |                                                            ^^^^^^
UndefinedIdentError: gone_e on line 3 in FILE
  3:17 | emit true ? 1 : gone_e
       |                 ^^^^^^
UndefinedIdentError: gone_f on line 4 in FILE
  4:16 | emit false and gone_f
       |                ^^^^^^"
names "of a module, in what is never compiled" 'import "std/str" as str\nif false { emit str.gone_a }\nproc f() { return true ? 1 : str.gone_b(1) }\nemit str.gone_c ?? str.gone_d ?? 1\n' \
"UndefinedIdentError: str.gone_a on line 2 in FILE
  2:21 | if false { emit str.gone_a }
       |                     ^^^^^^
UndefinedIdentError: str.gone_b on line 3 in FILE
  3:34 | proc f() { return true ? 1 : str.gone_b(1) }
       |                                  ^^^^^^"
names "beside a name that looks like one of raw mode" 'emit 1\n__typo(3)\nemit totel\n' \
"UndefinedIdentError: __typo on line 2 in FILE
  2:1 | __typo(3)
      | ^^^^^^
UndefinedIdentError: totel on line 3 in FILE
  3:6 | emit totel
      |      ^^^^^"
names "of a module, in what is never compiled" 'import "std/math" as math\nif false { emit math.gone_a }\nproc f() { if false { return math.gone_b(1) } }\nif false { emit [math.gone for math in []] }\n' \
"UndefinedIdentError: math.gone_a on line 2 in FILE
  2:22 | if false { emit math.gone_a }
       |                      ^^^^^^
UndefinedIdentError: math.gone_b on line 3 in FILE
  3:35 | proc f() { if false { return math.gone_b(1) } }
       |                                   ^^^^^^"
names "in types, also those that nothing tests" 'proc f(x: Strng, y: [Lst]): {Dct} { return {} }\ntype Many := [Itm]\nproc g() { for n: Nmb in [] { } }\n' \
"UndefinedIdentError: Strng (did you mean 'String'?) on line 1 in FILE
  1:11 | proc f(x: Strng, y: [Lst]): {Dct} { return {} }
       |           ^^^^^
UndefinedIdentError: Lst (did you mean 'List'?) on line 1 in FILE
  1:22 | proc f(x: Strng, y: [Lst]): {Dct} { return {} }
       |                      ^^^
UndefinedIdentError: Dct (did you mean 'Dict'?) on line 1 in FILE
  1:30 | proc f(x: Strng, y: [Lst]): {Dct} { return {} }
       |                              ^^^
UndefinedIdentError: Itm on line 2 in FILE
  2:15 | type Many := [Itm]
       |               ^^^
UndefinedIdentError: Nmb on line 3 in FILE
  3:19 | proc g() { for n: Nmb in [] { } }
       |                   ^^^"
names "in an interface" 'interface A extends Nmd { alloc a: Agd\n proc f(b: [Bd]): Res }\nemit 5 is Shp\n' \
"UndefinedIdentError: Nmd on line 1 in FILE
  1:21 | interface A extends Nmd { alloc a: Agd
       |                     ^^^
UndefinedIdentError: Agd on line 1 in FILE
  1:36 | interface A extends Nmd { alloc a: Agd
       |                                    ^^^
UndefinedIdentError: Bd on line 2 in FILE
  2:13 |  proc f(b: [Bd]): Res }
       |             ^^
UndefinedIdentError: Res on line 2 in FILE
  2:19 |  proc f(b: [Bd]): Res }
       |                   ^^^
UndefinedIdentError: Shp on line 3 in FILE
  3:11 | emit 5 is Shp
       |           ^^^"
names "of type parameters" 'proc f<T: Sh, U: {T}>(x: T, y: V): [Rs] { return T }\nclass A<T> extends Up<Item> {\n static proc m() { return [T] } }\n' \
"UndefinedIdentError: Sh on line 1 in FILE
  1:11 | proc f<T: Sh, U: {T}>(x: T, y: V): [Rs] { return T }
       |           ^^
UndefinedIdentError: V on line 1 in FILE
  1:32 | proc f<T: Sh, U: {T}>(x: T, y: V): [Rs] { return T }
       |                                ^
UndefinedIdentError: Rs on line 1 in FILE
  1:37 | proc f<T: Sh, U: {T}>(x: T, y: V): [Rs] { return T }
       |                                     ^^
UndefinedIdentError: T (it is a type parameter, and those are gone while the program runs) on line 1 in FILE
  1:50 | proc f<T: Sh, U: {T}>(x: T, y: V): [Rs] { return T }
       |                                                  ^ and on 1 more line
UndefinedIdentError: Up on line 2 in FILE
  2:20 | class A<T> extends Up<Item> {
       |                    ^^
UndefinedIdentError: Item on line 2 in FILE
  2:23 | class A<T> extends Up<Item> {
       |                       ^^^^"
names "of a type in a call" 'class A<T> { proc init(x: T) { } }\nemit A<Int>(5)\nemit Int\n' \
"UndefinedIdentError: Int (it is a type and no value: 'x is Int' can ask for it, and a call is written without types) on line 2 in FILE
  2:8 | emit A<Int>(5)
      |        ^^^ and on 1 more line"
names "in the types of fields" 'class A { alloc b: B?  alloc c: Ct := 1 }\nclass B { alloc many: [Dg]\n static alloc made: proc(A): Fx }\nproc p() { class D { alloc e: [E]  alloc g: [G] }\n class E { } }\n' \
"UndefinedIdentError: Ct on line 1 in FILE
  1:33 | class A { alloc b: B?  alloc c: Ct := 1 }
       |                                 ^^
UndefinedIdentError: Dg on line 2 in FILE
  2:24 | class B { alloc many: [Dg]
       |                        ^^
UndefinedIdentError: Fx on line 3 in FILE
  3:30 |  static alloc made: proc(A): Fx }
       |                              ^^
UndefinedIdentError: G on line 4 in FILE
  4:46 | proc p() { class D { alloc e: [E]  alloc g: [G] }
       |                                              ^"
printf ';;;omg\nalloc limit := 4\nproc over(x) { return x > limt }\n' > "$TMPDIR_TEST/names_module.omg"
names "of a module, and in one" 'import "std/str.omg" as str\nimport "names_module.omg" as m\nemit str.uper("a")\nemit m.ovr + m.other\nemit str.newer ?? 5\n' \
"UndefinedIdentError: limt (did you mean 'limit'?) on line 3 in MODULE
  3:27 | proc over(x) { return x > limt }
       |                           ^^^^
UndefinedIdentError: str.uper (did you mean 'str.upper'?) on line 3 in FILE
  3:10 | emit str.uper(\"a\")
       |          ^^^^
UndefinedIdentError: m.ovr (did you mean 'm.over'?) on line 4 in FILE
  4:8 | emit m.ovr + m.other
      |        ^^^
UndefinedIdentError: m.other on line 4 in FILE
  4:16 | emit m.ovr + m.other
       |                ^^^^^"

# A wrong number of arguments, of the file's own procs, a module's, builtins and raise: all of them at
# once with the names, each once, also where nothing ever runs. In a proc that takes a name from a module
# as a value it is not known.
names "calls with a wrong number of arguments" 'import "std/str" as str\nproc one(a) { return a }\nproc some(a, b := 2) { return one(a, b) }\nemit [one(1, 2), one(),\n    str.trim("a", 2) + totel, length()]\nif false { one(1, 2) str_find("a") }\nproc f(str, g) { return str.trim(1, 2) + g() }\nproc over() { proc inner() { return inner(1) } return some() }\nraise("a", "b", "c")\n' \
"SyntaxError: function 'one' expects 1 argument, got 2 on line 3 in FILE
  3:31 | proc some(a, b := 2) { return one(a, b) }
       |                               ^^^ and on 2 more lines
SyntaxError: function 'one' expects 1 argument, got 0 on line 4 in FILE
  4:18 | emit [one(1, 2), one(),
       |                  ^^^
SyntaxError: function 'str.trim' expects 1 argument, got 2 on line 5 in FILE
  5:9 |     str.trim(\"a\", 2) + totel, length()]
      |         ^^^^
UndefinedIdentError: totel on line 5 in FILE
  5:24 |     str.trim(\"a\", 2) + totel, length()]
       |                        ^^^^^
SyntaxError: function 'length' expects 1 argument, got 0 on line 5 in FILE
  5:31 |     str.trim(\"a\", 2) + totel, length()]
       |                               ^^^^^^
SyntaxError: function 'str_find' expects 2 to 3 arguments, got 1 on line 6 in FILE
  6:22 | if false { one(1, 2) str_find(\"a\") }
       |                      ^^^^^^^^
SyntaxError: function 'inner' expects 0 arguments, got 1 on line 8 in FILE
  8:37 | proc over() { proc inner() { return inner(1) } return some() }
       |                                     ^^^^^
SyntaxError: function 'some' expects 1 to 2 arguments, got 0 on line 8 in FILE
  8:55 | proc over() { proc inner() { return inner(1) } return some() }
       |                                                       ^^^^
SyntaxError: function 'raise' expects 0 to 2 arguments, got 3 on line 9 in FILE
  9:1 | raise(\"a\", \"b\", \"c\")
      | ^^^^^"
# An object that is made, also of a class that stands further down, and `super.init`. Not where the class above
# is what an expression gives, where the name gets another value, and where a parameter has it.
names "objects that are made with a wrong number of arguments" 'proc make() { return [Dog("a"), Cub()] }\nclass Animal { proc init(name, legs := 4) { self.name := name } }\nclass Dog extends Animal { proc init() { super.init() } }\nclass Cub extends Animal { static proc of(n) { return Cub(n, 4, 5) } }\nclass Odd extends (make == none ? Dog : Animal) { }\nclass Plain { }\nclass Given { }\nGiven := Animal\nif false { Plain(1) }\nproc f(Plain) { class Dog { proc init(a, b, c) { } } return [Plain(1), Dog(1, 2, 3)] }\nemit [Odd("a").name, Given("b").name, [Plain][0](1), f(length)]\n' \
"SyntaxError: function 'Dog' expects 0 arguments, got 1 on line 1 in FILE
  1:23 | proc make() { return [Dog(\"a\"), Cub()] }
       |                       ^^^
SyntaxError: function 'Cub' expects 1 to 2 arguments, got 0 on line 1 in FILE
  1:33 | proc make() { return [Dog(\"a\"), Cub()] }
       |                                 ^^^
SyntaxError: function 'super.init' expects 1 to 2 arguments, got 0 on line 3 in FILE
  3:48 | class Dog extends Animal { proc init() { super.init() } }
       |                                                ^^^^
SyntaxError: function 'Cub' expects 1 to 2 arguments, got 3 on line 4 in FILE
  4:55 | class Cub extends Animal { static proc of(n) { return Cub(n, 4, 5) } }
       |                                                       ^^^
SyntaxError: function 'Plain' expects 0 arguments, got 1 on line 9 in FILE
  9:12 | if false { Plain(1) }
       |            ^^^^^"
names "a builtin that is not called" 'try { emit 1 / 0 } except e {\n    raise\n}\nproc f(raise) { raise }\nexit\n' \
"UndefinedIdentError: raise (it is called like a proc: 'raise(\"ValueError\", \"what went wrong\")', or 'raise()' for the same error once more) on line 2 in FILE
  2:5 |     raise
      |     ^^^^^
UndefinedIdentError: exit (it is called with parentheses: exit()) on line 5 in FILE
  5:1 | exit
      | ^^^^"
# The same in procs above the import, and below one that stands behind a call; not where the name
# means something else.
printf ';;;omg\nclass Shape { proc init(v) { self.v := v } }\n' > "$TMPDIR_TEST/names_class.omg"
names "of a module that is imported further down" 'proc f() { return m.sum(1, 2) }\nproc g(m) { return m.nope(1, 2) }\nif false { emit m.nope }\nemit length([])\nimport "std/list" as m\nproc h() { return m.sum(1, 2, 3) + m.smu([1]) }\nproc i() { alloc m := {x: 1}\n return m.x }\nproc j() { return c.Shape(1, 2) }\nimport "names_class.omg" as c\n' \
"SyntaxError: function 'm.sum' expects 1 argument, got 2 on line 1 in FILE
  1:21 | proc f() { return m.sum(1, 2) }
       |                     ^^^
UndefinedIdentError: m.nope on line 3 in FILE
  3:19 | if false { emit m.nope }
       |                   ^^^^
SyntaxError: function 'm.sum' expects 1 argument, got 3 on line 6 in FILE
  6:21 | proc h() { return m.sum(1, 2, 3) + m.smu([1]) }
       |                     ^^^
UndefinedIdentError: m.smu (did you mean 'm.sum'?) on line 6 in FILE
  6:38 | proc h() { return m.sum(1, 2, 3) + m.smu([1]) }
       |                                      ^^^
SyntaxError: function 'c.Shape' expects 1 argument, got 2 on line 9 in FILE
  9:21 | proc j() { return c.Shape(1, 2) }
       |                     ^^^^^"
names "values for a text, as in Python" 'alloc name := "Ada"\nemit "Hello %%s" %% name\nproc f(a) { return "%%d of %%d" %% [a, 2] }\nemit 5 %% 3 + "%%"\n' \
"SyntaxError: values stand in the text itself, as in f\"{name} is {age}\", and '%' does not put them there on line 2 in FILE
  2:17 | emit \"Hello %s\" % name
       |                 ^ and on 1 more line"
printf 'class A { proc __rmod__(text) { return text + "!" } }\nemit "50 %%" %% A()\n' > "$TMPDIR_TEST/rmod.omg"
assert_eq "an object can make something of it" "50 %!" "$("$OMG_NATIVE" "$TMPDIR_TEST/rmod.omg" 2>&1 | tr -d '\r'; "$OMG_NATIVE" --check "$TMPDIR_TEST/rmod.omg" 2>&1)"

# What was probably meant: what is said about each name in a program of its own line.
cat > "$TMPDIR_TEST/meant_names.omg" <<'EOF'
class Shape {
    proc init() { self.width := 1 }
    proc area() { return widht }
    proc wide() { return width }
    proc twice() { return area() * 2 }
    proc round() { return aera() }
}
alloc myList := [1, 2]
proc inside() { alloc secret := 1 return secret }
proc outer() {
    alloc count := 1
    proc inner() { return cuont }
    return inner()
}
append(my_list, 3)
emit null
emit str(4)
emit json.parse("1")
emit secret
let x := 5
emit x
emit Shpe()
EOF
assert_eq "what was probably meant" "widht (did you mean 'self.width'?)
width (did you mean 'self.width'?)
area (did you mean 'self.area'?)
aera (did you mean 'self.area'?)
cuont (did you mean 'count'?)
my_list (did you mean 'myList'?)
null (did you mean 'none'?)
str (text is made with \"\" + value)
json (missing: import \"std/json.omg\" as json)
secret (only 'inside' has a variable of that name)
and 2 more" \
    "$("$OMG_NATIVE" "$TMPDIR_TEST/meant_names.omg" 2>&1 | tr -d '\r' | sed -n 's/^UndefinedIdentError: \(.*\) on line [0-9]* in .*/\1/p; /^and/p')"
assert_eq "the hint about a missing import knows each module" "$(cd std && for f in *.omg; do echo "${f%.omg}"; done | sort | tr '\n' ' ')" \
    "$(sed -n '/^alloc CC_STD := /,/]/p' src/compiler.omg | grep -o '"[a-z]*"' | tr -d '"' | sort | tr '\n' ' ')"
assert_eq "and of the last two" "let (a variable is made with 'alloc name := value')
Shpe (did you mean 'Shape'?)" \
    "$({ sed -n 1,7p "$TMPDIR_TEST/meant_names.omg"; tail -n 3 "$TMPDIR_TEST/meant_names.omg"; } | sed -E '/widht|wide|twice|aera/d' > "$TMPDIR_TEST/meant_last.omg"
       "$OMG_NATIVE" "$TMPDIR_TEST/meant_last.omg" 2>&1 | tr -d '\r' | sed -n 's/^UndefinedIdentError: \(.*\) on line [0-9]* in .*/\1/p')"

# In the REPL a proc can use what a later line declares. A module cannot.
assert_eq "in the REPL a name can come later" "5
UndefinedIdentError: limt (did you mean 'limit'?) on line 3 in names_module.omg
  3:27 | proc over(x) { return x > limt }" \
    "$(cd "$TMPDIR_TEST" && printf 'proc f() { return later }\nalloc later := 5\nf()\nimport "names_module.omg" as m\nquit\n' | "$OMG_NATIVE" 2>&1 | tr -d '\r' | sed 's/^\(>>> \)*//' | sed -n '/^5/,/|/p')"

section "Syntax: the bytecode knows the place of each instruction"

# tests/places/cases.omg says what can fail where; the other files are looked at for names
# and operators that do not stand where the bytecode has them.
assert_eq "cases, the standard library and the toolchain" "all in place" \
    "$("$OMG_NATIVE" tests/places/places.omg tests/places/cases.omg std/*.omg examples/*.omg src/omg.omg tests/conformance/types.omg tests/conformance/generators.omg 2>&1 | tr -d '\r' | tail -n +2)"
