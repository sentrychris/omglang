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
bad_program "for missing second ident"  'for k, in [1] {}\n'           "Expected identifier after ','"
# A nested proc cannot use a variable that its enclosing proc declares
# further down: the closure is built before that variable exists.
bad_program "nested proc reads a later local" \
    'proc outer() {\n  proc get() {\n    return late\n  }\n  alloc late := 1\n  return get()\n}\n' \
    "'late' is used in a nested proc before the enclosing proc declares it on line 4"
bad_program "nested proc calls a later sibling" \
    'proc outer() {\n  proc a() {\n    return b()\n  }\n  proc b() {\n    return 1\n  }\n  return a()\n}\n' \
    "'b' is used in a nested proc before the enclosing proc declares it on line 4"
bad_program "nested proc called with the wrong argument count" \
    'proc outer() {\n  proc f(a) {\n    return f(1, 2)\n  }\n  return f(1)\n}\n' \
    "function 'f' expects 1 argument, got 2"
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
bad_program "non-comp int dict key"      'emit {1: "a"}\n'                "Invalid dict key"
bad_program "list spread missing expr"   'emit [*]\n'                     "Unexpected token"
bad_program "list spread missing comma"  'emit [*a b]\n'                  "Expected ']'"
bad_program "dict spread missing expr"   'emit {**}\n'                    "Unexpected token"
bad_program "dict spread missing comma"  'emit {**a b: 1}\n'              "Expected '}'"
bad_program "bare try without handler"   'try { emit 1 }\n'               "Expected 'except' or 'finally' after 'try' block"
bad_program "lone finally"               'finally { emit 1 }\n'           "Unexpected token"
bad_program "dup alloc in finally"       'try { emit 1 } finally { alloc x := 1\nalloc x := 2 }\n' "already declared"
bad_program "dup alloc after finally"    'try { emit 1 } finally { alloc x := 1 }\nalloc x := 2\n' "already declared"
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
bad_program "invalid stmt in class body" 'class A { emit 1 }\n'                 "Only 'alloc', 'proc', and 'static' declarations are allowed in a class body"
bad_program "bad static in class body"   'class A { static emit 1 }\n'          "Expected 'alloc' or 'proc' after 'static' in class body"
bad_program "is missing rhs"             'emit 1 is\n'                          "Unexpected token"
bad_program "is not missing rhs"         'emit 1 is not\n'                      "Unexpected token"
