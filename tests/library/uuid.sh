# std/uuid beside the module uuid of Python: names of every kind (version 5), and random bytes.

command -v python3 >/dev/null 2>&1 || { echo "  (uuid beside Python skipped: python3 is not installed)"; return; }
cat > "$TMPDIR_TEST/uuids.py" <<'EOF'
import json, random, sys, uuid
r = random.Random(3)
out = []
for _ in range(2000):
    space = uuid.UUID(bytes=r.randbytes(16))
    name = "".join(r.choice(["a", "é", "漢", "😀", ".", "/", " ", "B"]) for _ in range(r.randint(0, 80)))
    written = r.choice([str(space), str(space).upper(), space.hex, "{" + str(space) + "}", space.urn])
    out.append([written, name, str(space), list(space.bytes), str(uuid.uuid5(space, name)), space.bytes[6] >> 4])
json.dump(out, sys.stdout)
EOF
cat > "$TMPDIR_TEST/uuids.omg" <<'EOF'
;;;omg
import "std/json" as json
import "std/uuid" as uuid
alloc wrong := 0
for [written, name, plain, b, five, version] in json.parse(read_file(args[1])) {
    if [uuid.parse(written), uuid.bytes_of(written), uuid.v5(written, name), uuid.version(written)] != [plain, b, five, version] { wrong += 1 }
}
emit f"{wrong} wrong"
EOF
python3 "$TMPDIR_TEST/uuids.py" > "$TMPDIR_TEST/uuids.json"
assert_eq "std/uuid and Python agree about 2,000 names" "0 wrong" "$("$OMG_NATIVE" "$TMPDIR_TEST/uuids.omg" "$TMPDIR_TEST/uuids.json" 2>&1 | tr -d '\r')"
