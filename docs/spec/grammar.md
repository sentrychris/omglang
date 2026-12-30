# The grammar

<!-- {% raw %} (this page shows template tags; keep the website from acting on them) -->

This is the whole grammar of OMG, in one place. It says which texts are programs. What they mean,
and the few things that a grammar cannot say, is in the [chapters](README.md).

The tests hold it against the compiler: every program in this repository has to fit it, a
program that is made from it by chance has to be accepted, and what a program becomes when a
word in it is lost, doubled or moved has to be refused or accepted by both
([tests/spec](../../tests/spec/README.md)).

| Written | Means |
| ------- | ----- |
| `"loop"` | this word or sign |
| `ID` | a [token](#tokens) of this kind |
| `a b` | `a`, then `b` |
| `a \| b` | one or the other |
| `[ a ]` | `a` or nothing |
| `{ a }` | `a` any number of times, also never |
| `( a )` | holds together |
| `& a` | here `a` follows, and it is not used up |
| `! a` | here `a` does not follow |

## Tokens

A text is read from the front. Blanks, tabs and carriage returns are left out, and so are comments:
from `#` to the end of the line, and from `/*` to the next `*/`. If the first line that
is not empty begins with `;;;omg`, it is left out as well. What is left is cut into tokens, each as
long as it can be:

```grammar tokens
NL      = line feed ;
ID      = ( letter | "_" ) { letter | "_" | digit }, but no word of the language ;
NUM     = digits
        | "0" ( "x" | "X" ) hex { [ "_" ] hex }
        | "0" ( "o" | "O" ) octal { [ "_" ] octal }
        | "0" ( "b" | "B" ) binary { [ "_" ] binary } ;
FNUM    = digits "." digits [ exponent ] | digits exponent ;
STR     = '"' { character | escape } '"' ;
FSTR    = 'f"' { character | escape | "{{" | "}}" | "{" expression [ ":" format ] "}" } '"' ;

digits   = digit { [ "_" ] digit } ;
exponent = ( "e" | "E" ) [ "+" | "-" ] digits ;
escape   = "\" ( "n" | "t" | "r" | "\" | '"' | "'" | "0" )
         | "\x" hex hex | "\u" hex hex hex hex | "\u{" hex { hex } "}" ;
format   = [ [ character ] ( "<" | ">" | "^" ) ] [ "+" ] [ "0" ] [ count ] [ "," ] [ "." count ]
           [ "x" | "X" | "b" | "o" | "f" ] ;
count    = digit { digit } | "{" expression "}" ;
```

`letter` is one of `a` to `z` and `A` to `Z`, `digit` one of `0` to `9`. `character` in a text is any one but `"` and `\`, line ends too; in an
f-string also not `{` and `}`. A `\` in front of any other character stands for itself.

The words of the language, none of which can be a name (all of them can be keys, `{if: 1}`):

```text
alloc and as break case class continue elif else emit except extends facts false finally for if
import in is loop match none not or proc return self static super true try
```

`defer`, `type`, `interface` and `yield` are names, and mean something else only at the beginning of a statement
where the grammar below has them. In a file that declares something called `yield`, that is still a name in front of `(`,
`[`, `-` and `+`.

The signs:

```text
( ) [ ] { } , . : ? + - * / % & | ^ ~ < > ** // << >> == != <= >= .. ..= ?? |>
:= += -= *= /= //= %= &= |= ^= <<= >>=
```

## Line ends

`NL` is a token like the others. The grammar says where there may be some: `nl` is any number of
them. Everywhere else a line end ends what stands before it.

Between `(` and `)` around an expression or a type there are none: those that stand there are left out
before the rest is read. That is so up to the next bracket inside: in `[ ]`, in `{ }` and in the
`( )` of a call or of parameters they are there again. A `(` belongs to a call or to parameters when it stands behind a
name, `self`, `proc`, a text or a closing bracket.

## Programs and statements

```grammar
program   = nl body EOF ;
body      = { { deferred nl } statement nl } ;
nl        = { NL } ;
block     = "{" nl body "}" ;

deferred  = "defer" & begins ( block | ! ( "alloc" | "proc" | "class" | "import" | "return"
            | "break" | "continue" | deferred ) statement ) ;
begins    = ID | "{" | "self" | "super" | "alloc" | "break" | "class" | "continue" | "emit" | "facts"
          | "for" | "if" | "import" | "loop" | "match" | "proc" | "return" | "try" ;

statement = "alloc" ID [ ":" type ] ":=" expression
          | "alloc" typed_pattern ":=" expression
          | "type" ID ":=" type
          | "interface" ID [ "extends" nl type_name { "," nl type_name } ] nl "{" nl { asked nl } "}"
          | pattern ":=" expression
          | target assign expression
          | call
          | "emit" expression
          | "facts" expression
          | "import" STR "as" ID
          | "if" expression block { nl ( "elif" | "else" "if" ) expression block } [ nl "else" block ]
          | "loop" expression block
          | "for" loop_name [ "," loop_name ] "in" expression block
          | "match" expression nl "{" nl { case nl } [ "else" nl block nl ] "}"
          | "try" block nl ( except { nl except } [ nl "finally" block ] | "finally" block )
          | "break"
          | "continue"
          | "return" ( expression | & ( NL | "}" | EOF ) )
          | "yield" & value expression
          | "proc" ID parameters block
          | "class" ID [ "extends" postfix ] nl "{" nl { member nl } "}" ;

value     = ID | NUM | FNUM | STR | FSTR | "true" | "false" | "none" | "proc" | "self" | "super"
          | "not" ! "in" | "~" | "-" | "+" | "(" | "[" | "{" ;

target    = ID | ( ID | "self" ) step { step } ;
step      = "." ID | "[" expression "]" ;
assign    = ":=" | "+=" | "-=" | "*=" | "/=" | "//=" | "%=" | "&=" | "|=" | "^=" | "<<=" | ">>=" ;
call      = ! ( "defer" begins | "type" ID | "interface" ID | "yield" value ) & ( ID | "self" | "super" | "[" ) postfix { "|>" nl or } ;

case      = "case" nl ( test nl { "," nl ! "{" test nl } ( [ "," nl ] | "if" nl expression nl )
                      | "alloc" nl fitting nl [ "if" nl expression nl ] ) block ;
test      = expression | compare nl range ;
except    = "except" [ ID [ ":" nl kind { "|" nl kind } ] ] block ;
kind      = ID { "." ID } ;

member    = [ "static" ] "alloc" ID ( ":" type [ ":=" expression ] | ":=" expression )
          | [ "static" ] "proc" ID parameters block ;
asked     = "alloc" ID ":" type
          | "proc" ID parameters ;

parameters = "(" nl [ parameter { "," nl parameter } [ "," nl ] ] ")" [ ":" type ] ;
parameter  = ID nl [ ":" nl type nl ] [ ":=" nl expression nl ] ;

loop_name     = ID [ ":" type ] | typed_pattern ;
typed_pattern = "[" nl [ typed_part nl { "," nl typed_part nl } [ "," nl ] ] "]"
              | "{" nl typed_field nl { "," nl typed_field nl } [ "," nl ] "}" ;
typed_part    = [ "*" ] ID [ ":" type ] | typed_pattern ;
typed_field   = ID [ ":" type ] | word "as" nl loop_name ;
pattern       = "[" nl [ part nl { "," nl part nl } [ "," nl ] ] "]" ;
part          = [ "*" ] ID | pattern | fields ;
fields        = "{" nl field nl { "," nl field nl } [ "," nl ] "}" ;
field         = ID | word "as" nl ( ID | pattern | fields ) ;

fitting       = ID [ ":" nl type ]
              | "[" nl [ fit_part nl { "," nl fit_part nl } [ "," nl ] ] "]"
              | "{" nl fit_field nl { "," nl fit_field nl } [ "," nl ] "}" ;
fit_part      = "*" ID [ ":" nl type ] | fitting | constant ;
fit_field     = ID [ ":" nl type ] | word ":" nl constant | word "as" nl ( fitting | constant ) ;
constant      = NUM | FNUM | STR | "-" ( NUM | FNUM ) | "true" | "false" | "none" | ID "." ID { "." ID } ;
```

Statements need nothing between them, not even a line end.

## Expressions

From what binds loosest to what binds tightest:

```grammar
expression = coalesce [ "?" nl expression nl ":" nl expression ] ;
coalesce   = pipe { "??" nl pipe } ;
pipe       = or { "|>" nl or } ;
or         = and { "or" nl and } ;
and        = not { "and" nl not } ;
not        = "not" not | comparison ;
comparison = range { compare nl range } ;
compare    = "==" | "!=" | "<" | "<=" | ">" | ">=" | "in" | "not" "in" | "is" | "is" "not" ;
range      = bit_or [ ( ".." | "..=" ) nl bit_or ] ;
bit_or     = bit_xor { "|" nl bit_xor } ;
bit_xor    = bit_and { "^" nl bit_and } ;
bit_and    = shift { "&" nl shift } ;
shift      = sum { ( "<<" | ">>" ) nl sum } ;
sum        = product { ( "+" | "-" ) nl product } ;
product    = sign { ( "*" | "/" | "//" | "%" ) nl sign } ;
sign       = ( "-" | "+" | "~" ) sign | power ;
power      = postfix [ "**" nl sign ] ;

postfix    = primary { "." ID | arguments | "[" index "]" } ! "[" ;
index      = expression
           | [ expression ] ":" [ expression ] [ ":" [ expression ] ] ;
arguments  = "(" nl [ ( by_place { "," nl by_place } { "," nl by_name } | by_name { "," nl by_name } ) [ "," nl ] ] ")" ;
by_place   = ! ( ID ":" ) expression nl ;
by_name    = ID ":" nl expression nl ;

primary    = NUM | FNUM | STR | FSTR | "true" | "false" | "none" | ID | "self"
           | "super" "." ID arguments
           | "(" expression ")"
           | "proc" parameters block
           | list
           | dict ;

list       = "[" nl [ item nl { "," nl item nl } [ "," nl ] ] "]"
           | "[" nl expression nl comprehension "]" ;
item       = [ "*" ] expression ;
dict       = "{" nl [ entry nl { "," nl entry nl } [ "," nl ] ] "}"
           | "{" nl expression nl ":" nl expression nl comprehension "}" ;
entry      = key nl ":" nl expression | "**" nl expression ;
key        = word | "[" nl expression nl "]" ;
word       = ID | STR
           | "alloc" | "and" | "as" | "break" | "case" | "class" | "continue" | "elif" | "else" | "emit" | "except"
           | "extends" | "facts" | "false" | "finally" | "for" | "if" | "import" | "in" | "is" | "loop" | "match"
           | "none" | "not" | "or" | "proc" | "return" | "self" | "static" | "super" | "true" | "try" ;
comprehension = "for" nl loop_name nl [ "," nl loop_name nl ] "in" nl expression nl
                [ "if" nl expression nl ] ;
```

## Types

```grammar
type     = one_type { "|" nl one_type } ;
one_type = ( type_name
           | "[" nl type nl "]"
           | "{" nl type nl "}"
           | "(" type ")"
           | "proc" "(" nl [ takes { "," nl takes } [ "," nl ] ] ")" [ ":" nl one_type ! "|" ] )
           ( "?" | ! "?" ) ;
takes    = [ ID nl ":" nl ] type nl ;
type_name = ID [ "." ID ] ;
```

## What the grammar does not say

A text can fit the grammar and be no program all the same. Each of these is a SyntaxError too:

| | |
| --- | --- |
| `break` and `continue` outside of a loop, `return` outside of a proc | [statements.jumps](05-statements.md) |
| `yield` outside of a proc or in an `init`, `return` with a value beside a `yield` | [procs.yield](06-procs.md) |
| `return`, `break` or `continue` that lead out of a `defer` | [statements.defer](05-statements.md) |
| `return`, `break` or `continue` that lead out of a `finally` | [errors.finally-leaves](09-errors.md) |
| a name that is declared twice at the top level of a file | [names.once](03-names.md) |
| two parameters, or two members of a class or an interface, with one name | [procs.parameters](06-procs.md), [classes.members](07-classes.md), [types.interfaces](08-types.md) |
| a parameter without a default value behind one that has one | [procs.defaults](06-procs.md) |
| a nested proc that uses what the proc around it declares further down | [names.above](03-names.md) |
| the wrong number of values for a proc or class that is known, or a name that it does not have | [procs.count, procs.names-wrong](06-procs.md) |
| one name for two arguments, and one that begins with `_` | [procs.names-wrong](06-procs.md) |
| `self` and `super` outside of a class | [classes.self](07-classes.md) |
| an `except` behind one that takes every error, or for a kind without a name in front of it | [errors.except](09-errors.md) |
| `type` in a block, a type with the name of a kind of value, a type for `_` in a pattern, two types for one name | [types.names](08-types.md) |
| more than one `*` in the `[ ]` of a pattern, `{_}` | [statements.pattern-rest, statements.pattern-fields](05-statements.md) |
| a type used as a value, and a type that is made of itself | [types.names](08-types.md) |
| an interface in a block, or one that extends itself or something that is no interface | [types.interfaces](08-types.md) |
| a type behind `is` that is more than one name | [types.is](08-types.md) |
| an import that is not found, or that leads back to its own file | [modules.path](10-modules.md) |
| a number that needs more than 64 bits | [source.numbers](01-source.md) |

<!-- {% endraw %} -->
