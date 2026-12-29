<!-- Made from std/xml.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/xml

XML, read and written: feeds, maps of sites, drawings, answers of older services, and the files inside of documents.

```omg
import "std/xml" as xml

alloc feed := xml.parse("<rss><channel><item><title>One</title></item><item id='2'/></channel></rss>")
[item.text_at("title", "?") for item in feed.find_all("channel/item")]    # ["One", "?"]
feed.find("**/item").xml()                                                # "<item><title>One</title></item>"

alloc note := xml.Element("note", {to: "Ada"}, "Fish & chips")
note.xml()                                                 # "<note to=\"Ada\">Fish &amp; chips</note>"
```

parse() makes a tree of a text. Reader goes through a file piece by piece, however large it
is, and each() does that with one element after the other. stringify() and Writer write.

**Strict.** What breaks a rule of XML 1.0 or of its namespaces is a ValueError that says the
line and the column, as the standard asks, and nothing is guessed. For pages of the web
there is `std/html`, which reads everything.

**From strangers.** Nothing is ever loaded: no other file and no address. Of a DTD at the
front of the file only short texts are taken, `<!ENTITY name "text">`. An entity that is
made of others, that has elements in it or that lies somewhere else is a ValueError when it
is used, so a small file cannot become a large one. Of the rules for attributes, `<!ATTLIST ...>`,
the usual values are taken: an element without an attribute that has one gets it. All other
rules in a DTD are passed over.

**Names** are as they are written in the file, with their prefix: "dc:creator". Whoever
wrote the file chose that prefix, and only the address behind it says what is meant. So a
program that reads files of others gives the option `names` with its own prefixes:

```omg
alloc atom := {names: {a: "http://www.w3.org/2005/Atom"}}
alloc one := xml.parse("<feed xmlns='http://www.w3.org/2005/Atom'><id>7</id></feed>", atom)
alloc two := xml.parse("<x:feed xmlns:x='http://www.w3.org/2005/Atom'><x:id>7</x:id></x:feed>", atom)
[one.name, one.text_at("a:id"), two == one]                # ["a:feed", "7", true]
```

With it a name whose address is not in `names` is written with the address, "{http://...}id",
and one without an address is just "id".

**Bytes** may be UTF-8, UTF-16, ISO-8859-1, ISO-8859-15 or Windows-1252, as the file says at
its front. A String is text already, and what it says about bytes does not count.

| | |
| --- | --- |
| [`Reader`](#reader) | Goes through XML from the front to the end, in any size: a file, a connection, bytes. |
| [`Reader.next`](#readernext) | Go on to what comes next. |
| [`Reader.get`](#readerget) | The value of an attribute of the element that began just now, or `other`. |
| [`Reader.attributes`](#readerattributes) | All attributes of the element that began just now. |
| [`Reader.text`](#readertext) | The text that it stands at, "" at a start or an end. |
| [`Reader.read_text`](#readerread_text) | All the text in the element that began just now, also that of the elements in it, up to its end. |
| [`Reader.read`](#readerread) | The element that began just now with all that is in it, up to its end. |
| [`Reader.skip`](#readerskip) | Go to the end of the element that began just now. |
| [`Reader.line`](#readerline) | The line in which what it stands at begins, from 1 on. |
| [`Reader.close`](#readerclose) | Closes the file, when a path was given. |
| [`Element`](#element) | An element with all that is in it. parse() makes them, and a program can make its own. |
| [`Element.get`](#elementget) | The value of an attribute, or `other` when there is none of that name. |
| [`Element.text`](#elementtext) | All the text in it, also that of the elements in it. |
| [`Element.find`](#elementfind) | The first element in this one that a way leads to, or none. |
| [`Element.find_all`](#elementfind_all) | All elements in this one that a way leads to, in the order of the file. |
| [`Element.text_at`](#elementtext_at) | The text of the first element that a way leads to, or `other` when there is none. |
| [`Element.add`](#elementadd) | Put an element or a text into this one, at its end. |
| [`Element.xml`](#elementxml) | The element as XML, without `<?xml ...?>` in front of it. |
| [`parse`](#parse) | The tree of a text: its outermost element. |
| [`each`](#each) | Reads XML of any size and calls `fn` with each element that `way` leads to, one after the other, without keeping them. |
| [`stringify`](#stringify) | An element with all that is in it as a file: a text that parse() reads again as the same. |
| [`Writer`](#writer) | Writes XML from the front to the end, for a file that is larger than the memory, or without a tree. |
| [`Writer.start`](#writerstart) | Begin an element. |
| [`Writer.text`](#writertext) | A text in the element that is open. |
| [`Writer.end`](#writerend) | End the element that was begun last. |
| [`Writer.element`](#writerelement) | An element with nothing but a text in it, or with nothing at all. |
| [`Writer.comment`](#writercomment) | A comment. |
| [`Writer.add`](#writeradd) | An element with all that is in it, or a text. |
| [`Writer.xml`](#writerxml) | All that was written, with the elements ended that are still open. |
| [`Writer.flush`](#writerflush) | Pass on to the file what was written so far. |
| [`Writer.close`](#writerclose) | End all elements that are still open, and close the file. |

## Reader

```omg
xml.Reader(source: String | List | Int | Dict, options: Dict := {})
```

Goes through XML from the front to the end, in any size: a file, a connection, bytes. It keeps
only the piece of the file that it stands at, 64 KB, or more where one text is longer.

```omg
alloc r := xml.Reader(to_bytes("<list><item id='1'>One</item><item id='2'>Two</item></list>"))
alloc all := []
loop r.next() != none {
    if r.kind == "start" and r.name == "item" { append(all, [r.get("id"), r.read_text()]) }
}
all                                    # [["1", "One"], ["2", "Two"]]
```

What it stands at after next() is in its fields:

- `kind`: "start" where an element begins, "end" where it ends, "text" between them. One like
  `<a/>` has a start and an end too
- `name`: of the element that begins or ends
- `space`: the address that its prefix stands for, "" without one
- `deep`: how many elements are open. At an "end" the one that ends does not count any more

`source` is a path, bytes, a handle or an object with a proc read(most), as for `io.Reader`.
Options:

- `names`: the program's own prefixes for addresses, `{a: "http://www.w3.org/2005/Atom"}`. An
  empty one, `{"": "http://..."}`, stands for names without a prefix. See the top of the page
- `blanks`: with `false`, texts of nothing but blanks and new lines are left out (`true`)
- `comments`: with `true` there are also the kinds "comment" and "instruction" (`false`). The
  `name` of `<?go fast?>` is "go", and its text "fast"
- `deepest`: how many elements may be inside of one another (1000)
- `entities`: texts for names like `&nbsp;` that a file uses without explaining them, as
  `{nbsp: "\u00A0"}`

## Reader.next

```omg
next(): String?
```

Go on to what comes next. Returns its kind, or none behind the end.

## Reader.get

```omg
get(name: String, other: Any := none): Any
```

The value of an attribute of the element that began just now, or `other`.

```omg
alloc r := xml.Reader(to_bytes("<a size='3'/>"))
[r.next(), r.get("size"), r.get("colour"), r.get("colour", "red")]    # ["start", "3", none, "red"]
```

## Reader.attributes

```omg
attributes(): {String}
```

All attributes of the element that began just now. With the option `names`, those that
say what prefixes mean (`xmlns:a`) are not among them.

```omg
alloc r := xml.Reader(to_bytes("<a size='3' colour='red'/>"))
[r.next(), r.attributes()]             # ["start", {size: "3", colour: "red"}]
```

## Reader.text

```omg
text(): String
```

The text that it stands at, "" at a start or an end. One text can come in several pieces,
where a comment is in it or a <![CDATA[...]]>. read_text() puts them together.

## Reader.read_text

```omg
read_text(): String
```

All the text in the element that began just now, also that of the elements in it, up to
its end. A ValueError when it stands at no start.

```omg
alloc r := xml.Reader(to_bytes("<p>One <b>two</b> three</p>"))
[r.next(), r.read_text(), r.kind]      # ["start", "One two three", "end"]
```

## Reader.read

```omg
read(): Element
```

The element that began just now with all that is in it, up to its end. A ValueError when
it stands at no start.

```omg
alloc r := xml.Reader(to_bytes("<list><item id='1'><name>Ada</name></item></list>"))
[r.next(), r.next()]                   # ["start", "start"]
r.read().text_at("name")               # "Ada"
```

## Reader.skip

```omg
skip()
```

Go to the end of the element that began just now. A ValueError when it stands at no start.

```omg
alloc r := xml.Reader(to_bytes("<a><b><c/>text</b><d/></a>"))
[r.next(), r.next(), r.name]           # ["start", "start", "b"]
r.skip()
[r.next(), r.name]                     # ["start", "d"]
```

## Reader.line

```omg
line(): Int
```

The line in which what it stands at begins, from 1 on.

## Reader.close

```omg
close()
```

Closes the file, when a path was given.

## Element

```omg
xml.Element(name: String, attributes: Dict? := none, children: List | String | Element := [])
```

An element with all that is in it. parse() makes them, and a program can make its own.

- `name`, as it is written: "dc:creator"
- `attributes`: a dict of texts
- `children`: a list of what is in it, elements and texts (String), in their order
- `space`: the address that the prefix of the name stands for, "" without one

All of them can be changed. Two elements are equal when all of that is.

```omg
alloc list := xml.Element("list")
list.add(xml.Element("item", {id: 1}, "One"))
list.children[0].attributes.new := "yes"
list.xml()                             # "<list><item id=\"1\" new=\"yes\">One</item></list>"
```

With the option `comments` a comment is an element "#comment" with a text in it, and
`<?go fast?>` is one "#instruction" with the attribute `name`, "go".

`children` is a list, or one text or element.

## Element.get

```omg
get(name: String, other: Any := none): Any
```

The value of an attribute, or `other` when there is none of that name.

```omg
alloc link := xml.parse("<a href='/news'/>")
[link.get("href"), link.get("title"), link.get("title", "")]    # ["/news", none, ""]
```

## Element.text

```omg
text(): String
```

All the text in it, also that of the elements in it. Comments do not count.

```omg
xml.parse("<p>One <b>two</b> three</p>").text()    # "One two three"
```

## Element.find

```omg
find(way: String): Element?
```

The first element in this one that a way leads to, or none. A way has the names of
elements with "/" between them. `*` is one of any name, and `**` stands for any number of
them, none too.

```omg
alloc shop := xml.parse("<shop><shelf><tea price='3'/></shelf><tea price='4'/></shop>")
shop.find("shelf/tea").get("price")                    # "3"
shop.find("tea").get("price")                          # "4"
[t.get("price") for t in shop.find_all("**/tea")]      # ["3", "4"]
shop.find("*").name                                    # "shelf"
shop.find("coffee")                                    # none
```

## Element.find_all

```omg
find_all(way: String): [Element]
```

All elements in this one that a way leads to, in the order of the file. See find().

```omg
alloc list := xml.parse("<list><item>1</item><item>2</item></list>")
[e.text() for e in list.find_all("item")]              # ["1", "2"]
list.find_all("shelf")                                 # []
```

## Element.text_at

```omg
text_at(way: String, other: Any := none): Any
```

The text of the first element that a way leads to, or `other` when there is none.

```omg
alloc item := xml.parse("<item><title>Tea</title><note/></item>")
[item.text_at("title"), item.text_at("note"), item.text_at("price"), item.text_at("price", "0")]    # ["Tea", "", none, "0"]
```

## Element.add

```omg
add(child: Element | String): Element
```

Put an element or a text into this one, at its end. Returns this one.

```omg
xml.Element("p").add("One ").add(xml.Element("b", {}, "two")).xml()    # "<p>One <b>two</b></p>"
```

## Element.xml

```omg
xml(options: Dict := {}): String
```

The element as XML, without `<?xml ...?>` in front of it. For the options see Writer.

```omg
xml.parse("<a><b/><c>1</c></a>").xml({indent: 2})      # "<a>\n  <b/>\n  <c>1</c>\n</a>"
```

## parse

```omg
xml.parse(text: String | List, options: Dict := {}): Element
```

The tree of a text: its outermost element. The options are those of Reader. For a file:
`xml.parse(read_file("feed.xml"))`, or with bytes when it may be in another set of letters
than UTF-8. A ValueError says where something is wrong.

```omg
alloc page := xml.parse("<page lang='en'>Hello <b>you</b></page>")
[page.name, page.get("lang"), page.children[0], page.children[1].name]    # ["page", "en", "Hello ", "b"]
xml.parse("<a><b></a>")                # ValueError
xml.parse("<a>Fish & chips</a>")       # ValueError
```

## each

```omg
xml.each(source: String | List | Int | Dict, way: String, fn: Proc | Dict, options: Dict := {})
```

Reads XML of any size and calls `fn` with each element that `way` leads to, one after the
other, without keeping them. The way begins with the outermost element, see Element.find().
When `fn` returns `false`, that was the last one. The source and the options are those of Reader.

```omg
alloc names := []
xml.each(to_bytes("<shop><item><name>Tea</name></item><item><name>Cake</name></item></shop>"), "shop/item", proc(item) {
    append(names, item.text_at("name"))
})
names                                  # ["Tea", "Cake"]
```

## stringify

```omg
xml.stringify(e: Element, options: Dict := {}): String
```

An element with all that is in it as a file: a text that parse() reads again as the same.
For the options see Writer.

```omg
alloc map := xml.Element("urlset", {xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9"})
map.add(xml.Element("url", {}, xml.Element("loc", {}, "https://example.com/?a=1&b=2")))
xml.stringify(map)
# "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\"><url><loc>https://example.com/?a=1&amp;b=2</loc></url></urlset>\n"
```

## Writer

```omg
xml.Writer(target: String | List | Int | Dict | None := none, options: Dict := {})
```

Writes XML from the front to the end, for a file that is larger than the memory, or without
a tree. Texts are given as they are meant: `<`, `&` and quotes are written so that they
mean nothing. What no XML can hold, like the character 0, becomes U+FFFD.

```omg
alloc w := xml.Writer()
w.start("feed", {version: 2})
w.element("title", {lang: "en"}, "Fish & chips")
w.element("empty")
w.end()
w.xml()    # "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<feed version=\"2\"><title lang=\"en\">Fish &amp; chips</title><empty/></feed>\n"
```

`target` is a path, a handle or an object with a proc write(bytes), as for `io.Writer`; with
none it is kept for xml(). Options:

- `indent`: with 2, each element stands in a line of its own, two blanks further in than the
  one that it is in. Where an element has a text in it, nothing is added (0: all in one line)
- `declaration`: with `true` it begins with `<?xml version="1.0" encoding="UTF-8"?>`
- `names`: prefixes for addresses, `{a: "http://www.w3.org/2005/Atom"}`. The outermost element
  says what they mean, and names with an address, "{http://www.w3.org/2005/Atom}id", are
  written with them. An address that is not in `names` gets a prefix where it is met

## Writer.start

```omg
start(name: String, attributes: Dict? := none)
```

Begin an element. An attribute that is `none` is left out, and others than texts are
written as `emit` shows them. ValueError when a name is none in XML, and for a second
element beside the outermost.

```omg
alloc w := xml.Writer(none, {declaration: false})
w.start("a", {n: 1, note: none})
w.start("b")
w.close()
w.xml()                                # "<a n=\"1\"><b/></a>"
xml.Writer().start("two words")        # ValueError
```

## Writer.text

```omg
text(s: String)
```

A text in the element that is open. ValueError when none is.

## Writer.end

```omg
end()
```

End the element that was begun last. ValueError when none is open.

## Writer.element

```omg
element(name: String, attributes: Dict? := none, text: String := "")
```

An element with nothing but a text in it, or with nothing at all.

## Writer.comment

```omg
comment(text: String)
```

A comment. "--" cannot stand in one and is written as "- -".

```omg
alloc w := xml.Writer(none, {declaration: false})
w.comment("made by hand")
w.element("a")
w.xml()                                # "<!--made by hand-->\n<a/>"
```

## Writer.add

```omg
add(e: Element | String)
```

An element with all that is in it, or a text.

## Writer.xml

```omg
xml(): String
```

All that was written, with the elements ended that are still open. ValueError when there
was no element, and when it went to a file.

## Writer.flush

```omg
flush()
```

Pass on to the file what was written so far.

## Writer.close

```omg
close()
```

End all elements that are still open, and close the file.
