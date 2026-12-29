"""Random templates and what Jinja makes of them, as JSON: [data, [[template, is it
HTML?, trim_lines?, result or null, why there is none], ...]]

    python3 random_templates.py SEED HOW_MANY OUT

tests/library/template.sh compares std/template with it, and the cases in jinja.json
were made with it.
"""
import json
import random
import sys

import jinja2

r = random.Random(int(sys.argv[1]))
HOW_MANY = int(sys.argv[2])
OUT = sys.argv[3]

DATA = {
    "n": 7, "m": -3, "z": 0, "f": 2.5, "name": "Ada <b>", "word": "hello world", "empty": "",
    "yes": True, "no": False, "nil": None, "xs": [3, 1, 2], "ys": ["b", "a", "C"], "none_": [],
    "rows": [[1, 2], [3, 4]], "d": {"a": 1, "b": "two", "c": [1, 2]},
    "users": [{"name": "Ada", "age": 36, "tags": ["x", "y"]}, {"name": "Bob & Co", "age": 7, "tags": []},
              {"name": "eve", "age": 21, "tags": ["<i>"]}],
    "text": "line one\nline two\n\nend", "é": "ü",
}

# An expression of each kind. `names` are what the template sets: [(name, kind), ...]


def number(depth, names):
    k = r.random()
    if depth <= 0 or k < .35:
        return r.choice(["n", "m", "z", "f", "1", "2", "10", "0.5", "xs[0]", "xs[-1]", "d.a", 'd["a"]', "users[0].age",
                         *[name for name, kind in names if kind == "number"]])
    if k < .6:
        return f"{number(depth - 1, names)} {r.choice(['+', '-', '*', '//', '%', '/'])} {number(depth - 1, names)}"
    if k < .7:
        return f"({number(depth - 1, names)})"
    if k < .75:
        return f"-{number(0, names)}"
    if k < .85:
        return r.choice([f"{array(depth - 1, names)}|length", f"{text(depth - 1, names)}|length", f"({number(depth - 1, names)})|abs",
                         f"({number(depth - 1, names)})|round|int", "xs|sum", "xs|max", "xs|min", "users|sum(attribute='age')",
                         "('12'|int)", "(n|float)"])
    if k < .95:
        return f"({number(depth - 1, names)} if {truth(depth - 1, names)} else {number(depth - 1, names)})"
    return f"({r.choice(['nope', 'd.nope', 'users[9]', 'users[0].nope'])}|default({number(depth - 1, names)}))"


def text(depth, names):
    k = r.random()
    if depth <= 0 or k < .35:
        return r.choice(["name", "word", "empty", '"x"', "'<&>'", '"q\\"t"', "ys[0]", "d.b", "text", "é", "users[1].name",
                         'users[2]["name"]', *[name for name, kind in names if kind == "text"]])
    if k < .6:
        name = r.choice(["upper", "lower", "trim", "capitalize", 'replace("l","LL")', "first", "last", "reverse", "string", "e",
                         'default("q")', 'd("q",true)', "urlencode"])
        return f"({text(depth - 1, names)})|{name}"
    if k < .75:
        return f"({text(depth - 1, names)} ~ {r.choice([text, number])(depth - 1, names)})"
    if k < .8:
        return f"{text(0, names)}[{r.choice(['1:', '0:2', ':-1', '::2', ':3', '-2:'])}]"
    if k < .9:
        return f"({text(depth - 1, names)} if {truth(depth - 1, names)} else {text(depth - 1, names)})"
    if k < .95:
        return f"({array(depth - 1, names)}|join({r.choice(['', chr(34) + ', ' + chr(34), chr(39) + '<' + chr(39)])}))"
    return f"({text(depth - 1, names)} or {text(depth - 1, names)})"


def array(depth, names):
    k = r.random()
    if depth <= 0 or k < .4:
        return r.choice(["xs", "ys", "none_", "rows", "[1, 2, 3]", '["a", n]', "users[0].tags", "d.c", "range(3)|list",
                         "range(1, 6, 2)|list", "[1, 2]"])
    if k < .7:
        return f"{array(depth - 1, names)}|{r.choice(['reverse|list', 'list'])}"
    if k < .8:
        return r.choice(["(xs|sort)", "(ys|sort)"])
    if k < .9:
        return r.choice(['(users|map(attribute="name")|list)', '(users|sort(attribute="age")|map(attribute="name")|list)',
                         "(xs + [4, 4]|unique|list)", "(xs|sort(reverse=true))", "([5,5,1]|unique|list)", "(xs|batch(2)|list)",
                         "(d|keys|list)"])
    return f"(xs + {r.choice(['[9]', 'd.c', 'none_'])})"


def truth(depth, names):
    k = r.random()
    if depth <= 0 or k < .2:
        return r.choice(["yes", "no", "true", "false", "n", "z", "empty", "name", "none_", "xs", "nil"])
    if k < .5:
        return f"{number(depth - 1, names)} {r.choice(['==', '!=', '<', '<=', '>', '>='])} {number(depth - 1, names)}"
    if k < .6:
        return f"{text(depth - 1, names)} {r.choice(['==', '!=', '<', '>'])} {text(depth - 1, names)}"
    if k < .7:
        return f"({truth(depth - 1, names)} {r.choice(['and', 'or'])} {truth(depth - 1, names)})"
    if k < .78:
        return f"not {truth(depth - 1, names)}"
    if k < .86:
        return r.choice([f"{number(0, names)} in xs", f"{number(0, names)} not in {array(depth - 1, names)}", "'a' in d",
                         f"{text(0, names)} in {text(0, names)}", "n in [1, 7]"])
    return r.choice(["nope is defined", "n is defined", "d.nope is not defined", "n is odd", "m is even", "n is divisibleby(7)",
                     "word is string", "n is number", "nil is none", "d is mapping", "xs is iterable", "1 < n < 9"])


def between():
    return r.choice(["", "", "", " ", "\n", "\n  ", " \n", "x", "<p>", 'a "b" & c\n', "\t", "}} ", "{ ", "% "])


def tag(s):
    return "{%" + r.choice(["", "", "", "-"]) + " " + s + " " + r.choice(["", "", "", "-"]) + "%}"


def place(e):
    return "{{" + r.choice(["", "", "", "- ", " "]) + e + r.choice(["", " ", " ", " -"]) + "}}"


made = 0


def body(depth, names, in_loop=False, outside=False):
    global made
    out = ""
    for _ in range(r.randint(1, 4)):
        out += between()
        k = r.random()
        if k < .45 or depth <= 0:
            out += place(r.choice([number, text, text, array, truth])(r.randint(0, 3), names))
        elif k < .6:
            out += tag("if " + truth(2, names)) + body(depth - 1, names, in_loop)
            for _ in range(r.choice([0, 0, 1, 2])):
                out += tag("elif " + truth(2, names)) + body(depth - 1, names, in_loop)
            if r.random() < .5:
                out += tag("else") + body(depth - 1, names, in_loop)
            out += tag("endif")
        elif k < .8:
            name = r.choice(["x", "y", "n", "it"])
            items = array(2, names)
            condition = " if " + r.choice([f"{name} != 1", "loop_ok is not defined", name]) if r.random() < .2 else ""
            kind = r.random()
            if kind < .15:
                head, inner = "for k, v in d|items", names + [("k", "text")]
            elif kind < .3:
                head, inner = "for u in users", names + [("u.name", "text"), ("u.age", "number")]
            else:
                head, inner = f"for {name} in {items}{condition}", [one for one in names if one[0] != name] + [(name, "any")]
            inner = inner + [("loop." + one, "number") for one in ("index", "index0", "length", "revindex", "revindex0")]
            last = place("u.name") if .15 <= kind < .3 else place("loop.first")
            out += tag(head) + body(depth - 1, inner, True)
            out += r.choice(["", place("loop.index"), place("loop.last"), place('loop.cycle("odd","even")'), last])
            if r.random() < .3:
                out += tag("else") + body(depth - 1, names, in_loop)
            out += tag("endfor")
        elif k < .9 and not in_loop:
            made += 1
            if k < .87:
                kind = r.choice(["number", "text"])
                out += tag(f"set s{made} = " + (number if kind == "number" else text)(2, names))
            else:
                kind = "text"
                out += tag(f"set s{made}") + body(0, names) + tag("endset")
            names = names + [(f"s{made}", kind)]
        elif k < .93:
            out += "{#" + r.choice(["", "-"]) + " c {{ x }} \n " + r.choice(["", "-"]) + "#}"
        elif k < .95:
            out += tag("raw") + "{{ n }}{% if %}\n" + tag("endraw")
        elif k < .98:
            head = tag("with q = " + number(1, names) + ", p = " + text(1, names))
            out += head + body(depth - 1, names + [("q", "number"), ("p", "text")], in_loop) + tag("endwith")
        else:
            out += tag("filter " + r.choice(["upper", 'replace("a","b")', "trim"])) + body(0, names) + tag("endfilter")
    return out + between()


def finalize(x):
    """Values as std/template writes them."""
    if x is None:
        return ""
    if x is True or x is False:
        return "true" if x else "false"
    return json.dumps(x, ensure_ascii=False) if isinstance(x, (list, dict, tuple)) else x


cases = []
jinja2.filters.FILTERS["keys"] = list
while len(cases) < HOW_MANY:
    trim = r.random() < .3
    html = r.random() < .6
    env = jinja2.Environment(autoescape=html, trim_blocks=trim, lstrip_blocks=trim, undefined=jinja2.StrictUndefined,
                             keep_trailing_newline=True, finalize=finalize)
    source = body(3, [], outside=True)
    want = why = None
    try:
        want = env.from_string(source).render(DATA)
    except Exception as e:
        why = f"{type(e).__name__}: {e}"
        if r.random() < .8:
            continue
    cases.append([source, html, trim, want, why])
with open(OUT, "w", encoding="utf-8") as f:
    json.dump([DATA, cases], f, ensure_ascii=False)
