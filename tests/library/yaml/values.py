# std/yaml beside PyYAML.
#
#   values.py make SEED MANY FILE     random values, and each as YAML that PyYAML writes, in many styles
#   values.py check FILE WRITTEN      does PyYAML read what std/yaml has written of them?
import json, random, re, sys
import yaml

r = random.Random(int(sys.argv[2]) if sys.argv[1] == "make" else 0)
words = """null Null ~ true True FALSE yes No on off y n = << .inf -.inf .NaN 0 1 -1 1.5 0x1f 0o17 017 0b11 1_000 12:30 1:2 190:20:30.15 2026-12-29
2001-12-14t21:59:43.10-05:00 1e3 1e+3 .5 5. - -- --- ... .. . ? : , [ ] { } # & * ! | > ' " % @ ` a b e3""".split()
bits = [" ", "  ", "\n", "\n\n", "\t", ":", ": ", " #", "#", "- ", "-", "? ", "|", ">", "'", "\"", "\\", "é", "漢", "😀", "\u0085", "\u00a0",
        "\u2028", "\ufeff", "\r", "\r\n", "\x07", "\x7f", "\x00", "\ufffe", "a", "b", "c", "word", "longer text", "{", "}", "[", "]", ",", "&a", "*a", "!x",
        "%", "@", "`", "0", "1", "9", ".", "e", "+", "_", "="]
# What is a number in version 1.2 and a text in 1.1, which PyYAML writes. (U+0085 and U+2028 end a line there, and no longer in 1.2.)
only_new = re.compile(r"[-+]?(\.[0-9]+|[0-9]+(\.[0-9]*)?)([eE][-+]?[0-9]+)?|0o[0-7]+|0x[0-9a-fA-F]+")

def text():
    k = r.random()
    if k < .25: return r.choice(words)
    if k < .35: return "".join(r.choice("0123456789+-.:_eExXoOaTZ ") for _ in range(r.randint(1, 7)))
    if k < .4: return " ".join(r.choice(["some", "words", "of", "text", "and", "more"]) for _ in range(r.randint(1, 60)))
    if k < .41: return r.choice("ab") * r.choice([999, 1000, 1001, 1023, 1024, 1025, 2000])
    return "".join(r.choice(bits) for _ in range(r.randint(0, 8)))

def value(deep):
    k = r.random()
    if deep < 5 and k < .25: return [value(deep + 1) for _ in range(r.randint(0, 4))]
    if deep < 5 and k < .55: return {text(): value(deep + 1) for _ in range(r.randint(0, 4))}
    if k < .6: return r.choice([None, True, False])
    if k < .66: return r.choice([0, 1, -1, r.randint(-2**63, 2**63 - 1), r.randint(-1000, 1000)])
    if k < .72: return r.choice([0.5, -1.25, 1e30, 1e-7, 1.5e300, -2.5e-300, 123456.789, r.random() * 10 ** r.randint(-20, 20)])
    return text()

def means_the_same(v):
    if isinstance(v, str): return not only_new.fullmatch(v) and "\u0085" not in v and "\u2028" not in v
    if isinstance(v, list): return all(map(means_the_same, v))
    if isinstance(v, dict): return all(map(means_the_same, v)) and all(map(means_the_same, v.values()))
    return True

def only_texts(v):
    if isinstance(v, list): return all(map(only_texts, v))
    if isinstance(v, dict): return all(map(only_texts, v.values()))
    return isinstance(v, str)

if sys.argv[1] == "make":
    out = []
    for _ in range(int(sys.argv[3])):
        v = value(0)
        style = dict(default_flow_style=r.choice([None, True, False]), width=r.choice([20, 80, 1000]), indent=r.choice([2, 3, 4, 7]),
                     allow_unicode=r.random() < .5, explicit_start=r.random() < .3, sort_keys=False)
        # (Given a style, PyYAML writes the number 1 as `! "1"`, which is a text.)
        if only_texts(v): style["default_style"] = r.choice([None, "'", '"', "|", ">"])
        dumper = r.choice([yaml.SafeDumper, getattr(yaml, "CSafeDumper", yaml.SafeDumper)])
        text_of_it = yaml.dump(v, Dumper=dumper, **style) if means_the_same(v) else None
        # Once in some thousand times PyYAML breaks a long line in the middle of an escape, and cannot read it itself.
        if text_of_it is not None and json.dumps(yaml.safe_load(text_of_it)) != json.dumps(v): text_of_it = None
        out.append({"value": v, "text": text_of_it, "style": repr(style)})
    json.dump(out, open(sys.argv[4], "w"))
else:
    many = wrong = 0
    readers = [yaml.SafeLoader] + ([yaml.CSafeLoader] if hasattr(yaml, "CSafeLoader") else [])
    for one, text in zip(json.load(open(sys.argv[2])), json.load(open(sys.argv[3]))):
        many += 1
        for reader in readers:
            try: got = yaml.load(text, Loader=reader)
            except yaml.YAMLError as e: got = str(e)
            # (as JSON, since 1 == True == 1.0 in Python)
            if json.dumps(got) != json.dumps(one["value"]):
                wrong += 1
                if wrong < 5: print(repr(text), repr(got), repr(one["value"]), reader)
    print(f"{many} read, {wrong} other")
