<!-- Made from std/url.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/url

Addresses of the web, taken apart and put together.

```omg
import "std/url" as url

alloc a := url.parse("https://example.org/songs?by=Miles%20Davis#top")
a.host                                     # "example.org"
url.parse_query(a.query).by                # "Miles Davis"
url.join("https://example.org/songs/1", "../faq")    # "https://example.org/faq"
```

It works on texts only and fetches nothing. The rules are those of RFC 3986.

| | |
| --- | --- |
| [`encode_component`](#encode_component) | A text as it can stand in any part of an address: all but letters, digits and `-._~` becomes `%` and two digits for each byte. |
| [`decode_component`](#decode_component) | The way back. |
| [`parse_query_pairs`](#parse_query_pairs) | What stands behind the `?` of an address, as pairs of a name and a value. |
| [`parse_query`](#parse_query) | The same as a dict. |
| [`build_query`](#build_query) | The way back, from a dict or from pairs. |
| [`parse`](#parse) | An address taken apart: `{scheme, userinfo, host, port, path, query, fragment}`. |
| [`format`](#format) | An address out of its parts. |
| [`join`](#join) | What `reference` means on a page at the address `base`, as a link there or in the answer of a server: RFC 3986, section 5.2. |

## encode_component

```omg
url.encode_component(s: String): String
```

A text as it can stand in any part of an address: all but letters, digits and `-._~`
becomes `%` and two digits for each byte.

```omg
url.encode_component("Miles Davis & co")   # "Miles%20Davis%20%26%20co"
```

## decode_component

```omg
url.decode_component(s: String): String
```

The way back. A `+` stays one.

```omg
url.decode_component("Miles%20Davis")      # "Miles Davis"
url.decode_component("100%")               # ValueError
```

## parse_query_pairs

```omg
url.parse_query_pairs(qs: String): [[String]]
```

What stands behind the `?` of an address, as pairs of a name and a value. In it a `+` is a
blank.

```omg
url.parse_query_pairs("tag=a&tag=b")       # [["tag", "a"], ["tag", "b"]]
```

## parse_query

```omg
url.parse_query(qs: String): {String}
```

The same as a dict. Of a name that is there several times the last value is kept.

```omg
url.parse_query("by=Miles+Davis&year=1959")        # {by: "Miles Davis", year: "1959"}
```

## build_query

```omg
url.build_query(params: Dict | List): String
```

The way back, from a dict or from pairs.

```omg
url.build_query({by: "Miles Davis", year: 1959})   # "by=Miles%20Davis&year=1959"
```

## parse

```omg
url.parse(raw_url: String): Dict
```

An address taken apart: `{scheme, userinfo, host, port, path, query, fragment}`. What is
not there is "", but `port` is none. An address that begins with its path will do too.

```omg
url.parse("http://localhost:8080/a?b=1").port      # 8080
url.parse("/a?b=1").path                           # "/a"
url.parse("http://x:port/")                        # ValueError
```

## format

```omg
url.format(parts: Dict): String
```

An address out of its parts. What is left out is not there. The parts go into it as they are:
what comes from people goes through `encode_component` or `build_query` first. A `?` or `#` that
`query` or `fragment` begins with is not doubled.

```omg
url.format({scheme: "https", host: "example.org", path: "/songs", query: "by=a"})
    # "https://example.org/songs?by=a"
```

## join

```omg
url.join(base: String, reference: String): String
```

What `reference` means on a page at the address `base`, as a link there or in the
answer of a server: RFC 3986, section 5.2.

  url.join("http://a/b/c?x", "../d")          "http://a/d"
  url.join("http://a/b/c?x", "?y")            "http://a/b/c?y"
  url.join("http://a/b/c?x", "//b/d")         "http://b/d"
  url.join("http://a/b/c?x", "https://b/")    "https://b/"

Nothing is looked at but the marks between the parts: what is in them stays as it is
written, also when it cannot be in an address. `parse` is stricter.
