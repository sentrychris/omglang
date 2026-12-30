<!-- Made from std/template.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

<!-- {% raw %} (this page shows template tags; keep the website from acting on them) -->

# std/template

Texts with places to fill in, for web pages, mails and configuration files.

```omg
import "std/template" as template

template.render("Hello {{ name }}!", {name: "Ada"})    # "Hello Ada!"
alloc list := "{% for p in people %}{{ loop.index }}. {{ p.name | upper }}\n{% else %}nobody\n{% end %}"
template.render(list, {people: [{name: "Ada"}, {name: "Linus"}]})    # "1. ADA\n2. LINUS\n"
```

Who knows Jinja, Twig or Django knows most of it. compile() makes a Template of a
text, which can be filled in again and again; render() does both at once. A Loader
has a whole folder of templates, which can include and extend each other.

## Places and tags

- `{{ name }}` writes a value, `{# ... #}` is a comment
- `{% if a %} ... {% elif b %} ... {% else %} ... {% end %}`
- `{% for x in list %} ... {% else %} ... {% end %}`, where `else` is for an empty list.
  `for key, value in dict`, and `for x in list if x.good`. In it are `loop.index` (from 1),
  `loop.index0`, `loop.revindex`, `loop.first`, `loop.last`, `loop.length`, `loop.parent`
  for the loop around, and `loop.cycle("odd", "even")`
- `{% set x = 1 %}`, and `{% set x %} ... {% end %}` for a longer text. What is set in a
  loop for the first time is gone behind it
- `{% with x = 1, y = 2 %} ... {% end %}`: names for a part of the template
- `{% include "menu.html" %}` puts in another template, which sees all that is here.
  Behind it may stand `ignore missing`, `with {title: "x"}` and `only`: only that
- `{% extends "base.html" %}` takes another template and puts others in place of its
  `{% block name %} ... {% end %}`. `{{ super() }}` is what the block was there, and
  `{{ self.name() }}` writes a block once more
- `{% macro field(name, size=20) %} ... {% end %}` is called as `{{ field("age") }}`. It sees
  what it is given, the data, and what its file sets outside of everything else.
  `{% import "forms.html" as forms %}` is for those of another file, `forms.field("age")`,
  and so is `{% from "forms.html" import field, button as b %}`
- `{% filter upper %} ... {% end %}` puts a whole text through filters
- what is between a tag `raw` and a tag `endraw` is written as it is

In place of `end` there may be `endif`, `endfor`, `endblock` and so on; only `raw` has to end
with `endraw`. A `-` at the inside of a tag, `{%- if a -%}`, takes away the white space on that
side of it.

## Expressions

Texts in " or ', numbers, `true`, `false`, `none`, `[1, 2]`, `{a: 1}`; `a.b`, `a["b"]`, `a[0]`,
`a[-1]`, `a[1:3]`; `+ - * / // % **`; `~` puts texts together; `== != < <= > >=`, `in`, `not in`,
`and`, `or`, `not`; `a if b else c` or `b ? a : c`; `a ?? b` when `a` is not there or none. `a and b`
and `a or b` give one of the two, as in `{{ name or "nobody" }}`. `x is` can be followed by
`defined`, `none`, `empty`, `odd`, `even`, `divisibleby(3)`, `string`, `number`, `boolean`, `list`,
`dict` and, with `not`, the opposite. `range(3)` is `[0, 1, 2]`.

A proc in the data can be called, `{{ link("home") }}`. The methods of an object cannot,
and what begins with `_` in it cannot be read. Nothing else of the program is in reach,
and no file but through the Loader.

## Filters

`{{ value | filter }}`, and one behind the other.

- For texts: `upper`, `lower`, `title`, `capitalize`, `trim`, `replace(old, new)`,
  `truncate(length, end="…")`, `wrap(width)`, `indent(4)`, `split(",")`, `lines` (a list),
  `nl2br` (line ends as <br>), `url` (for a part of an address; a dict becomes a=1&b=2)
- For lists: `length`, `first`, `last`, `join(", ")`, `sort`, `reverse`, `unique`, `sum`, `min`,
  `max`, `batch(3)` (lists of three) and `map("name")` (that field of each). `join`, `sort`,
  `sum`, `min`, `max` and `unique` take `attribute="name"` too, and `sort` takes `reverse=true`
- For dicts: `items`, `keys`, `values`
- For numbers: `round(2)`, `fixed(2)` (always two digits: 2.50), `group` (1,234,567), `abs`,
  `int`, `float`
- For all: `default("x")` when there is nothing, `default("x", true)` also when it is empty,
  `json`, `string`, `escape`, `safe`

## HTML

In a template for HTML every value is escaped, so that it is text there and nothing else,
whatever is in it. That is so for names that end in .html, .htm, .xhtml, .xml, .svg, .rss or
.atom, and also when a template has no name or one without an ending. For .txt, .conf,
.md and all others it is not. Endings such as .j2 and .tmpl do not count, so "page.html.j2"
is HTML. The option `escape` says it for sure.

What is HTML already has to be marked: safe(text) in the program, `{{ text | safe }}` in the
template. What macros, `super()` and `{% set x %}` give is marked. `trim`, `indent`, `join` and
`~` keep the mark; what other filters make of it is a text again, and so it is escaped.

Escaping alone does not help everywhere, so a template looks at the HTML around each
`{{ }}`, also when a block or an included file comes into a tag or a script. Where a text
would not be safe there is an error, which says what to write:

- in a <script> and in attributes such as `onclick`: `{{ x | json }}`, without quotation marks
  around it. Numbers can be written as they are
- in a tag outside of quotation marks, `<a title={{ x }}>`, there can be only words: put
  quotation marks around it
- where the branches of an `if` end in different places of the HTML, or a loop does not end
  in the place where it began, such as one in a tag and one behind it

An address that begins with `javascript:` becomes `#`. That is all that is looked at in an
address: do not let strangers choose the one of a <script>, a style sheet or a frame. In a
<style> and in `style=""` a value can say more than you want, but not run a script.

A file that is no HTML by its name comes into HTML as text, but into a <script> or a
<style> as a part of it.

## Templates from strangers

A template can only read what it is given, and has limits: `steps` for the time it takes, and
`size` for the characters that it makes. With those that hold without an option, the worst
templates we could think of ended within 4 seconds, and took less than 350 MB. Set them
lower where that is too much. The time that the program's own procs take is not counted.
And who writes a template for HTML can write any HTML, with scripts in it: html.clean() of
std/html is for that.

## For those who know Jinja

`{% set %}` in a loop changes a name that was there before the loop. What is missing is an
error, also in `if`, but for `x is defined`, `default` and `??`. `"x" | int` is an error without
a value to take instead, `int(0)`. The key in `{a: 1}` is the text "a". `none` is written as
nothing, and lists and dicts as JSON. A block sees the names of the loop around it.

| | |
| --- | --- |
| [`Safe`](#safe) | HTML that is right as it is: `text` is not escaped. safe() makes one. |
| [`safe`](#safe-1) | A text that is HTML already, for the data of a template: it is written as it is. |
| [`Template`](#template) | A template that was read. compile() and Loader.load() make them. |
| [`Template.render`](#templaterender) | The text with everything filled in. |
| [`compile`](#compile) | Read a template, to fill it in later and perhaps many times. |
| [`render`](#render) | Fill in a text at once. |
| [`Loader`](#loader) | Templates that belong together, by their names: a folder, a dict of texts, or a proc that gives the text of a name, or none. |
| [`Loader.get`](#loaderget) | The template of that name, or none when there is none. |
| [`Loader.load`](#loaderload) | The same, and a ValueError when there is none. |
| [`Loader.render`](#loaderrender) | Load a template and fill it in. |

## Safe

```omg
template.Safe(text: String, sure: Bool := true)
```

HTML that is right as it is: `text` is not escaped. safe() makes one.

`sure` is false for what a template made: it is right between the tags, and no more is known.

## safe

```omg
template.safe(text: String): Safe
```

A text that is HTML already, for the data of a template: it is written as it is. Only for
what the program made itself, or what html.clean() of std/html has looked through.

```omg
template.render("{{ a }} {{ b }}", {a: "<br>", b: template.safe("<br>")})    # "&lt;br&gt; <br>"
```

## Template

```omg
template.Template(text: String, options: Dict)
```

A template that was read. compile() and Loader.load() make them. It has the fields `name`
and `escape`: whether it is one for HTML.

## Template.render

```omg
render(data: Dict := {}): String
```

The text with everything filled in. A Template can be used as often as one likes,
also from a proc that a template calls. ValueError when something is missing or does
not fit, with the name of the template and the line.

```omg
alloc t := template.compile("{{ n }} x {{ n }} = {{ n * n }}")
t.render({n: 7})    # "7 x 7 = 49"
t.render({})        # ValueError
```

## compile

```omg
template.compile(text: String, options: Dict := {}): Template
```

Read a template, to fill it in later and perhaps many times. ValueError when it is none,
with the line where that shows.

Options:

- `name`: what it is called, for messages, and to know whether it is HTML
- `escape`: true for HTML and false for other texts. Without it the name says so, see above
- `missing`: "empty" when names that are not there are to be empty; without it, or with
  "error", they are a ValueError
- `trim_lines`: true when a line with nothing but `{% %}` and comments in it is to leave no
  empty line behind, as with trim_blocks and lstrip_blocks in Jinja
- `filters`: filters of the program, a dict of procs. Each gets the value, and then the arguments
- `globals`: a dict of values that are there besides the data, in macros too
- `loader`: a Loader, for `include`, `extends` and `import`
- `steps`: how much it can do before it is a ValueError, 10,000,000 without it. A step is a
  place that is filled in, a turn of a loop, a call, a filter, or going through some of a long list
- `size`: how many characters it can make, 100,000,000 without it. What is made on the
  way counts too, and each value that is written and each thing in a new list is 16 more

An option of another name is a ValueError.

```omg
alloc shout := {filters: {shout: proc(s, n) { return s + list_join(list_repeat("!", n), "") }}}
template.compile("{{ word | shout(3) }}", shout).render({word: "Hi"})    # "Hi!!!"
template.compile("{% if %}")                                              # ValueError
```

## render

```omg
template.render(text: String, data: Dict := {}, options: Dict := {}): String
```

Fill in a text at once. The options are those of compile().

```omg
template.render("{{ a }} & {{ b }}", {a: "x < y", b: 2.5})                      # "x &lt; y & 2.5"
template.render("{{ a }} & {{ b }}", {a: "x < y", b: 2.5}, {escape: false})     # "x < y & 2.5"
template.render("port={{ port }}\n", {port: 80}, {name: "server.conf"})        # "port=80\n"
template.render("{{ nme }}", {name: "Ada"})                                      # ValueError
template.render("{{ nme }}", {name: "Ada"}, {missing: "empty"})                  # ""
template.render("{{ nme | default('you') }}", {name: "Ada"})                     # "you"
```

## Loader

```omg
template.Loader(source: String | Dict | Proc, options: Dict := {})
```

Templates that belong together, by their names: a folder, a dict of texts, or a proc
that gives the text of a name, or none.

```omg
alloc pages := template.Loader({
    "base.html": "<title>{% block title %}Us{% end %}</title>{% block main %}{% end %}",
    "news.html": "{% extends 'base.html' %}{% block main %}<p>{{ text }}</p>{% end %}"
})
pages.render("news.html", {text: "1 < 2"})    # "<title>Us</title><p>1 &lt; 2</p>"
pages.load("nothing.html")                    # ValueError
```

A name is a path in the folder with "/" in it, such as "mail/welcome.txt". It can never
lead out of it: names with "..", with "\" or ":", and those that begin with "/" are a
ValueError. (A link in the folder is followed.)

`source` is the path of the folder, a dict or a proc. The options are those of
compile() without `name` and `loader`, for all templates of it, and `check`: false not
to look at each use whether a file has changed.

## Loader.get

```omg
get(name: String): Template?
```

The template of that name, or none when there is none. It is read once and then kept
until its text changes. ValueError when the name or the template is wrong.

## Loader.load

```omg
load(name: String): Template
```

The same, and a ValueError when there is none.

## Loader.render

```omg
render(name: String, data: Dict := {}): String
```

Load a template and fill it in.

<!-- {% endraw %} -->
