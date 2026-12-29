# std/xml beside expat, the parser that Python has: random documents, most of them
# damaged a little. Both have to take the same ones, and to read the same in them.

command -v python3 >/dev/null 2>&1 || { echo "  (xml beside Python skipped: python3 is not installed)"; return; }

cat > "$TMPDIR_TEST/xml_make.py" <<'EOF'
import base64, json, random, sys
import xml.parsers.expat as expat
R = random.Random(7)
names = ["a", "b", "item", "x:a", "y:item", "é", "a-b", "_c.1", "xml:lang"]
texts = ["one", "&lt;", "&amp;", "&#65;", "&#x20AC;", " ", "\n", "\r\n", "\r", "\t", "é", "😀", ">", "]]", "&quot;", "<![CDATA[x<&y]]>",
         "<!-- c -->", "<?go fast?>", "&apos;", '"', "'", "=", "/", "&e;", "&f;", ""]
bits = [b"<", b">", b"&", b'"', b"'", b"/", b" ", b"=", b"!", b"?", b"-", b"x", b"\xff", b"\x01", b"]]>", b"--", b":", b"\xc3", b";", b"#", b"0"]

def element(deep):
    name = R.choice(names[:8])
    s = "<" + name
    if R.random() < .2:
        s += R.choice([' xmlns:x="u:x"', ' xmlns:y="u:y"', ' xmlns="u:d"', ' xmlns=""', " xmlns:x='u:y'"])
    for _ in range(R.choice([0, 0, 1, 2])):
        value = "".join(R.choice(texts[:15] + ["k"]) for _ in range(R.randint(0, 3)))
        s += R.choice([" ", "\n", "  "]) + R.choice(names) + R.choice(["=", " = "]) + '"' + value + '"'
    if R.random() < .2:
        return s + R.choice(["/>", " />"])
    s += ">"
    for _ in range(R.randint(0, 4)):
        s += element(deep + 1) if deep < 5 and R.random() < .5 else "".join(R.choice(texts) for _ in range(R.randint(0, 3)))
    return s + "</" + name + R.choice([">", ">", " >"])

def document():
    s = R.choice(["", "", '<?xml version="1.0"?>', '<?xml version="1.0" encoding="UTF-8" standalone="yes" ?>\n', "<!-- x -->", "\ufeff",
                  '<!DOCTYPE a [<!ENTITY e "E1">]>',
                  '<!DOCTYPE a [<!ENTITY e "E1"><!ATTLIST a b CDATA "x &e; &#9;y" item NMTOKENS "  p  q " a-b (k|l) #IMPLIED>' +
                  '<!ATTLIST b xmlns:x CDATA "u:z" x:a CDATA #FIXED "1" _c.1 CDATA #REQUIRED><!ATTLIST a b CDATA "2" é ID \'&lt;\'>]>'])
    b = (s + '<r xmlns:x="u:x" xmlns:y="u:y">' + element(0) + "</r>" + R.choice(["", "\n", "<!--e-->", "<?z?>"])).encode()
    # What stands in front is left as it is: there std/xml takes a little more, and says so.
    front = len(s.encode())
    if R.random() < .6:
        b = bytearray(b)
        for _ in range(R.choice([1, 1, 1, 2, 3])):
            i = R.randrange(front, len(b))
            k = R.random()
            if k < .35:
                del b[i:i + R.choice([1, 1, 2, 5])]
            elif k < .7:
                b[i:i] = R.choice(bits)
            else:
                b[i] = R.choice(b"<>&\"'/ =!?-x:;[]%\x80\xc3a")
    return bytes(b)

def read(b):
    out = []
    x = expat.ParserCreate(namespace_separator="}")
    x.ordered_attributes = True
    def called(n):
        parts = n.split("}")
        if parts[0].endswith("1998/namespace"):
            return "xml:" + parts[1]
        return n if len(parts) == 1 else "{" + parts[0] + "}" + parts[1]
    def start(name, notes):
        out.append("(" + called(name))
        for i in range(0, len(notes), 2):
            out.append("@" + called(notes[i]) + "=" + notes[i + 1])
    def text(s):
        if out and out[-1][0] == "'":
            out[-1] += s
        else:
            out.append("'" + s)
    x.StartElementHandler = start
    x.EndElementHandler = lambda n: out.append(")")
    x.CharacterDataHandler = text
    try:
        x.Parse(b, True)
    except expat.ExpatError:
        return None
    return out

with open(sys.argv[1], "w", encoding="ascii") as f:
    for _ in range(4000):
        b = document()
        f.write(base64.b64encode(b).decode() + "\t" + json.dumps(read(b)) + "\n")
EOF
cat > "$TMPDIR_TEST/xml_read.omg" <<'EOF'
;;;omg
import "std/bytes" as bytes
import "std/files" as files
import "std/json" as json
import "std/str" as str
import "std/xml" as xml

class Drip {
    alloc at := 0
    proc init(data, most) {
        self.data := data
        self.most := most
    }
    proc read(most) {
        alloc piece := self.data[self.at:self.at + self.most < length(self.data) ? self.at + self.most : length(self.data)]
        self.at += length(piece)
        return piece
    }
}
proc read(b, size) {
    alloc out := []
    try {
        alloc r := xml.Reader(Drip(b, size), {names: {}})
        loop r.next() != none {
            if r.kind == "start" {
                append(out, "(" + r.name)
                for name, value in r.attributes() { append(out, "@" + name + "=" + value) }
            } elif r.kind == "end" { append(out, ")") } elif out[-1][:1] == "'" { out[-1] += r.text() } else { append(out, "'" + r.text()) }
        }
    } except e: ValueError { return none }
    return out
}
alloc taken := 0
alloc wrong := 0
for i, line in files.lines(args[1]) {
    alloc [b, want] := str.split(line, "\t")
    b := to_bytes(bytes.base64_decode(b))
    want := json.parse(want)
    alloc got := read(b, i % 40 + 1)
    if want != none { taken += 1 }
    if got != want {
        wrong += 1
        emit [bytes_to_string(b), got, want]
    } elif got != none {
        alloc e := xml.parse(b, {names: {}})
        if xml.parse(xml.stringify(e), {names: {}}) != e or xml.parse(xml.stringify(xml.parse(b))) != xml.parse(b) { emit ["written", bytes_to_string(b)] }
    }
}
emit f"{wrong} wrong, more than 1000 taken: {taken > 1000}"
EOF
PYTHONIOENCODING=utf-8 python3 "$TMPDIR_TEST/xml_make.py" "$TMPDIR_TEST/xml_documents"
assert_eq "std/xml beside expat: 4,000 random documents" "0 wrong, more than 1000 taken: true" \
    "$("$OMG_NATIVE" "$TMPDIR_TEST/xml_read.omg" "$TMPDIR_TEST/xml_documents" 2>&1 | tr -d '\r' | tail -n 12)"
