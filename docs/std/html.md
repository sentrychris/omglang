<!-- Made from std/html.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/html

HTML, read as a browser reads it.

```omg
import "std/html" as html

alloc page := html.parse("<title>News</title><ul><li class=new>One<li>Two</ul>")
page.find("title").text()                         # "News"
[li.text() for li in page.find_all("ul > li")]    # ["One", "Two"]
page.find("li.new").html()                        # "<li class=\"new\">One</li>"

"<b>" + html.escape("Fish & chips") + "</b>"      # "<b>Fish &amp; chips</b>"
html.clean("<b onclick=x()>Hello</b><script>x()</script>")    # "<b>Hello</b>"
html.text_of("<p>Hello<p>World")                  # "Hello\n\nWorld"
```

parse() makes a tree of any text, also of one that is full of mistakes, by the
rules of the HTML standard. It is the tree that a browser makes of it. A tree is
made of nodes, see Node, and find() finds elements by selectors as in CSS.

Nothing here ever runs a script, loads a picture or asks another computer: a
script is a text like others.

escape() is for a text that a program puts into HTML. clean() is for HTML that
somebody else wrote: it leaves nothing in it but what is harmless.

Texts from strangers cannot make any of this take long. Reading takes time and
memory by the length of the text, elements are at most 512 deep, and the time for a
selector is that for its parts times the elements of the tree.

| | |
| --- | --- |
| [`escape`](#escape) | The text with & < > " and ' written so that they mean nothing in HTML. |
| [`unescape`](#unescape) | The text that a piece of HTML without tags stands for: &amp; and the 2,230 other names of the HTML standard, and numbers as in &#233; and &#xE9;. |
| [`Node`](#node) | A piece of a page: an element, a text and so on. parse() makes them, and a program can make some itself and put them into a tree. |
| [`Node.get`](#nodeget) | The value of an attribute, or `other` when there is none of that name. |
| [`Node.text`](#nodetext) | All the text in it, put together as it is, also that of scripts and styles. |
| [`Node.find`](#nodefind) | The first element in it that a selector fits, or none. |
| [`Node.find_all`](#nodefind_all) | All elements in it that a selector fits, in the order of the page. |
| [`Node.matches`](#nodematches) | Does a selector fit this element? |
| [`Node.html`](#nodehtml) | The node as HTML, with everything in it. parse() makes the same tree of that again, but for the few that no HTML stands for: a <p> in a <p>, which a program can make, or an element with a <plaintext> in it, which nothing can end. |
| [`Node.inner_html`](#nodeinner_html) | What is in the node as HTML, without its own tags. |
| [`Node.add`](#nodeadd) | Put a node into this one, at the end or in front of `before`, one of its children. |
| [`Node.remove`](#noderemove) | Take the node out of the tree that it is in, with everything in it. |
| [`parse`](#parse) | The tree of a page, as a browser would build it. |
| [`text_of`](#text_of) | What there is to read in a page or in a part of one, as plain text: for a search, or for a mail that is sent as text too. |
| [`TAGS`](#tags) | What clean() allows without other options: the elements, their attributes ("*" is any element) and the beginnings of addresses. |
| [`ATTRIBUTES`](#attributes) |  |
| [`SCHEMES`](#schemes) |  |
| [`clean`](#clean) | HTML from somebody else, a comment or a mail, with nothing left in it but what is allowed: no scripts, no styles, nothing that happens on a click, and only addresses that are harmless. |

## escape

```omg
html.escape(s: String): String
```

The text with & < > " and ' written so that they mean nothing in HTML. It can then
stand between tags, and in the value of an attribute that has quotation marks
around it. In a <script>, in a <style> or as an address it is not made safe by this.

```omg
html.escape("a < b & \"c\"")    # "a &lt; b &amp; &quot;c&quot;"
html.escape("it's")             # "it&#39;s"
```

## unescape

```omg
html.unescape(s: String): String
```

The text that a piece of HTML without tags stands for: &amp; and the 2,230 other
names of the HTML standard, and numbers as in &#233; and &#xE9;. It is read as a
browser reads it: some names are known without the semicolon too, a number that is no
character gives U+FFFD, and what is no name stays as it is.

```omg
html.unescape("Caf&eacute; &lt;3 &#x1F600;")    # "Café <3 😀"
html.unescape("AT&T &copy 2027 &nonsense;")     # "AT&T © 2027 &nonsense;"
```

## Node

```omg
html.Node(kind: String, name: String := "", attributes: Dict? := none, value: String := "")
```

A piece of a page: an element, a text and so on. parse() makes them, and
a program can make some itself and put them into a tree.

```omg
alloc list := html.parse("<ul><li>One</ul>").find("ul")
alloc item := html.Node("element", "li", {"class": "new"})
item.add("Two & three")
list.add(item)
list.html()    # "<ul><li>One</li><li class=\"new\">Two &amp; three</li></ul>"
```

What a node has:

- `kind`: "element", "text", "comment", "document" for a page, "fragment" for a
  piece of one, "doctype", or "instruction" for <?name value?>
- `name`: of an element, in small letters ("div"). In drawings some names have
  capitals ("foreignObject")
- `attributes`: a dict of texts, in the order in which they were written. A doctype
  has "public" and "system" in it
- `value`: the text of a text, a comment or an instruction
- `children`: a list of nodes, and `parent`: the node that this one is in, or none
- `space`: "svg" or "math" for an element of a drawing or a formula, otherwise ""
- `number`: a number that no other node has

What is in a <template> are its children, as in any other element. Two nodes are
equal when they are the same one. A tree is changed with add() and remove(), which
keep `children` and `parent` together; attributes and `value` can be set.

A new node that is in no tree. An element has a name and perhaps attributes, a
text and a comment have a value: `html.Node("text", "", {}, "Hello")`.

## Node.get

```omg
get(name: String, other: Any := none): Any
```

The value of an attribute, or `other` when there is none of that name.

```omg
alloc link := html.parse("<a href='/news'>News</a>").find("a")
link.get("href")            # "/news"
link.get("title")           # none
link.get("title", "")       # ""
```

## Node.text

```omg
text(): String
```

All the text in it, put together as it is, also that of scripts and styles. For
text that people are to read there is text_of().

```omg
html.parse("<p>One <b>two</b> three").find("p").text()    # "One two three"
```

## Node.find

```omg
find(selector: String): Node?
```

The first element in it that a selector fits, or none. A selector is written as
in CSS:

- `p`, `*`, `#top`, `.new`, and several of them for one element: `p.new.big`
- `[href]`, `[type=text]`, and with `~=` a word of the value, `^=` its beginning,
  `$=` its end, `*=` a part of it, `|=` as in `[lang|=en]`. Behind the value may
  stand `i`: capitals do not matter
- `ul li` for what is in another, `ul > li` for what is right in it, `h1 + p` for
  the next one, `h1 ~ p` for one that comes later beside it
- `:first-child`, `:last-child`, `:only-child`, `:nth-child(2n+1)`,
  `:nth-last-child(2)`, the same five with `-of-type`, `:empty`, `:root`
- `:not(...)` and `:is(...)` with selectors in them, `a, b` for one or the other
- `:scope` for the node that is asked, and `> li` for what is right in that

Capitals count in classes and ids and not in names of elements and attributes.
What is around the node counts too: `list.find("ul li")` finds an item although
the `ul` is `list` itself. What is no selector, or one that is not in this list,
is a ValueError, and so is one with more than 60 parts. That is stricter than
a browser, which closes a `[` at the end by itself and passes over a mistake
inside of `:is()`.

```omg
alloc page := html.parse("<h1>A</h1><p>one<p class='x y'>two<p>three")
page.find("h1 + p").text()           # "one"
page.find("p.y").text()              # "two"
page.find("p:last-child").text()     # "three"
page.find("table")                   # none
page.find("p:hover")                 # ValueError
```

## Node.find_all

```omg
find_all(selector: String): [Node]
```

All elements in it that a selector fits, in the order of the page. See find().

```omg
alloc page := html.parse("<p>one<p class=x>two<p>three")
[p.text() for p in page.find_all("p:not(.x)")]    # ["one", "three"]
page.find_all("li")                               # []
```

## Node.matches

```omg
matches(selector: String): Bool
```

Does a selector fit this element? See find().

```omg
html.parse("<ul><li>x</ul>").find("li").matches("ul > *")    # true
```

## Node.html

```omg
html(): String
```

The node as HTML, with everything in it. parse() makes the same tree of that again,
but for the few that no HTML stands for: a <p> in a <p>, which a program can make, or
an element with a <plaintext> in it, which nothing can end.

```omg
html.parse("<!doctype html><p>1 < 2").html()
# "<!DOCTYPE html><html><head></head><body><p>1 &lt; 2</p></body></html>"
```

## Node.inner_html

```omg
inner_html(): String
```

What is in the node as HTML, without its own tags.

```omg
html.parse("<p>One <b>two").find("p").inner_html()    # "One <b>two</b>"
```

## Node.add

```omg
add(child: Node | String, before: Node? := none): Node
```

Put a node into this one, at the end or in front of `before`, one of its
children. A text may be given as it is. A node that is somewhere else already
is taken from there, and of a "fragment", as parse() makes them with `inside`,
its children are put in. Returns this node. ValueError for a page, for a node in
which this one is, and when `before` is not in here.

```omg
alloc p := html.parse("<p>two").find("p")
p.add("three")
p.add(html.Node("element", "br"), p.children[1])
p.html()    # "<p>two<br>three</p>"
```

## Node.remove

```omg
remove(): Node
```

Take the node out of the tree that it is in, with everything in it. Returns it.
For one that is in none it does nothing.

```omg
alloc page := html.parse("<p>one <b>two</b> three")
page.find("b").remove()
page.find("p").text()    # "one  three"
```

## parse

```omg
html.parse(source: String | Bytes, options: Dict := {}): Node
```

The tree of a page, as a browser would build it. Every text has one: what is
missing is put in (<html>, <head>, <body>, <tbody>), and mistakes are put right as
the standard says. A byte list is taken as UTF-8, and what is none in it as U+FFFD.

Options:

- `inside`: the text is a piece of a page that stands in an element of that name.
  The result is a node of the kind "fragment". A <tr> is only one in a "tbody", and
  nearly everything is as usual in a "div"
- `scripts`: true to read a <noscript> as a browser does that runs scripts: what is
  in it is a text then. Without it these are elements like others
- `depth`: so many elements can be in each other, 10 to 1000, and 512 without it,
  as in browsers. The tags of what would be deeper are left out, and what
  is in it stays

An option of another name is a ValueError.

```omg
alloc page := html.parse("<p>One<p>Two")
page.html()       # "<html><head></head><body><p>One</p><p>Two</p></body></html>"
alloc piece := html.parse("One <b>two", {inside: "div"})
piece.html()      # "One <b>two</b>"
[child.kind for child in piece.children]    # ["text", "element"]
```

## text_of

```omg
html.text_of(source: Node | String, options: Dict := {}): String
```

What there is to read in a page or in a part of one, as plain text: for a
search, or for a mail that is sent as text too. `source` is a node or HTML.

Paragraphs, headings and the like get lines of their own, with an empty line
around those that have one in a browser. White space is one space, `&nbsp;` too, but
for <pre>. The cells of a table have a tab between them, items begin with "- " or their number,
and lines of a quotation with "> ". A picture is its `alt`. Scripts, styles, the
head, fields of forms and what is hidden are left out.

With the option `links` as true, a link has its address behind it, unless that is
what it says.

```omg
html.text_of("<h1>News</h1><ul><li>One<li>Two &amp; <b>three</b></ul>")
# "News\n\n- One\n- Two & three"
html.text_of("See <a href='https://omg.org'>here</a>.", {links: true})
# "See here <https://omg.org>."
```

## TAGS

```omg
html.TAGS
```

What clean() allows without other options: the elements, their attributes ("*" is
any element) and the beginnings of addresses. To allow more, write for example
`{tags: [*html.TAGS, "video"]}`.

## ATTRIBUTES

```omg
html.ATTRIBUTES
```

## SCHEMES

```omg
html.SCHEMES
```

## clean

```omg
html.clean(source: String, options: Dict := {}): String
```

HTML from somebody else, a comment or a mail, with nothing left in it but what is
allowed: no scripts, no styles, nothing that happens on a click, and only addresses
that are harmless. What comes out can stand in a page between tags, as it is.
(Not in an attribute, a <script> or a <style>.)

The text is read into a tree and written anew from it. So whatever tricks are in it,
half tags, attributes in the wrong place, codes in place of letters, what comes out is
proper HTML with every element closed, and however a browser puts that together, there
is nothing in it that is not allowed.

An element that is not allowed goes and leaves its content behind. Scripts, styles,
drawings, frames, fields of forms and other things whose content is no text go with
all of it.

Options:

- `tags`: a list of the elements that are allowed, in place of TAGS
- `attributes`: which attributes each can have, in place of ATTRIBUTES. "*" is for all.
  One that holds an address has to have a harmless one, or it is left out
- `schemes`: how addresses may begin, in place of SCHEMES. "data" means pictures only
- `relative`: false to leave out addresses that do not say on which computer
- `rel`: what each link gets as its `rel`, "nofollow noopener" without it: a search
  engine is not to count it. "" for nothing, and then `rel` may be among `attributes`

<script>, <style>, <iframe>, <svg>, `style`, `onclick` and the like cannot be allowed,
to try it is a ValueError, and so is an option of another name.

Pictures tell their server who looks at them, and when. Where this matters, as in mails,
leave "img" out of `tags`. With `id`, `name` or `class` allowed, strangers can take the
names that a page's own scripts and styles look for.

```omg
html.clean("<p>Hi <a href='javascript:x()'>you</a> & <img src=x onerror=y()>")
# "<p>Hi <a>you</a> &amp; <img src=\"x\"></p>"
html.clean("<a href='https://omg.org'>OMG</a>")
# "<a href=\"https://omg.org\" rel=\"nofollow noopener\">OMG</a>"
html.clean("<h1>Big</h1> <b>bold</b>", {tags: ["b", "i"]})    # "Big <b>bold</b>"
html.clean("x", {tags: ["script"]})                            # ValueError
```
