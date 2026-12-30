# std/ini beside configparser of Python: random files, and those of this computer.

command -v python3 >/dev/null 2>&1 || { echo "  (ini beside Python skipped: python3 is not installed)"; return; }

cat > "$TMPDIR_TEST/ini.py" <<'EOF'
import configparser, glob, json, random, re, sys
random.seed(3)
out = []
def add(text):
    # There Python has other rules on purpose: "[a = 1" has the name "[a", and a comment
    # ends a value that goes on in the next line.
    if re.search(r"(?m)^[ \t]*\[[^\]\n]*$|^[ \t]*\[.*\][^\n]*[^\]\s][ \t\r]*$|^[ \t]*[;#].*\n[ \t]+\S", text):
        return
    p = configparser.RawConfigParser(strict=False, empty_lines_in_values=False, default_section="\0")
    p.optionxform = str
    try:
        p.read_string("[ top ]\n" + text)
        want = {s: dict(p.items(s)) for s in p.sections()}
        top = want.pop(" top ")
        if set(top) & set(want):
            return
        want = {**top, **want}
        for d in [want, *(v for v in want.values() if isinstance(v, dict))]:
            for k, v in d.items():
                if isinstance(v, str):
                    d[k] = v.lstrip("\n")               # a value that begins in the next line
    except configparser.Error:
        want = None
    out.append({"text": text, "want": want})
words = ["a", "bc", "é", "x y", "1.5", "[", "]", "=", ":", ";", "#", " ", "  ", "%", "$", "\\", "/"]
for turn in range(3000):
    lines = []
    for _ in range(random.randint(0, 7)):
        k = random.random()
        some = "".join(random.choices(words, k=random.randint(1, 4)))
        name = random.choice(["a", "b", "long name", "é", "c.d"])
        if k < 0.2: lines.append(f"[{random.choice(['s', 't', 'u v'])}]")
        elif k < 0.3: lines.append(random.choice([";", "#", " ;"]) + some)
        elif k < 0.4: lines.append("")
        elif k < 0.5: lines.append("   " + some)
        elif k < 0.55: lines.append(some)
        else: lines.append(name + random.choice(["=", " = ", ": ", " : "]) + some)
    add(random.choice(["\n", "\n", "\r\n"]).join(lines))
for f in glob.glob("/usr/lib/systemd/system/*.service") + glob.glob("/usr/share/applications/*.desktop"):
    text = open(f, encoding="utf-8").read()
    if '"' not in text and "'" not in text and "\\\n" not in text:
        add(text)
json.dump(out, open(sys.argv[1], "w"))
EOF
cat > "$TMPDIR_TEST/ini.omg" <<'EOF'
;;;omg
import "std/ini" as ini
import "std/json" as json
alloc wrong := 0
alloc right := 0
for one in json.parse(read_file(args[1])) {
    alloc got := none
    try { got := ini.parse(one.text) } except _: ValueError { }
    if got == one.want { right += 1 } else {
        wrong += 1
        if wrong < 4 { emit [one.text, got, one.want] }
    }
}
emit right > 2000 ? f"{wrong} wrong" : f"only {right} right"
EOF
python3 "$TMPDIR_TEST/ini.py" "$TMPDIR_TEST/ini.json"
assert_eq "std/ini reads as Python does" "0 wrong" "$("$OMG_NATIVE" "$TMPDIR_TEST/ini.omg" "$TMPDIR_TEST/ini.json" 2>&1 | tr -d '\r')"
