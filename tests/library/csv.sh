# std/csv beside the module csv of Python: random tables that each reads from the other.

command -v python3 >/dev/null 2>&1 || { echo "  (csv beside Python skipped: python3 is not installed)"; return; }

cat > "$TMPDIR_TEST/tables.py" <<'EOF'
import csv, json, random, sys
random.seed(7)
parts = ["a", "bc", "é", '"', '""', ",", ";", "\n", "\r\n", "\t", " ", "1.5", "", "'"]
tables = []
for turn in range(400):
    delim = random.choice(",;\t")
    rows = [["".join(random.choices(parts, k=random.randint(0, 4))) for _ in range(random.randint(1, 4))]
            for _ in range(random.randint(1, 5))]
    name = f"{sys.argv[1]}/{turn}.csv"
    how = random.choice([csv.QUOTE_MINIMAL, csv.QUOTE_ALL])
    with open(name, "w", newline="", encoding=random.choice(["utf-8", "utf-8-sig"])) as f:
        csv.writer(f, delimiter=delim, lineterminator=random.choice(["\n", "\r\n"]), quoting=how).writerows(rows)
    tables.append({"file": name, "delim": delim, "rows": rows})
json.dump(tables, open(f"{sys.argv[1]}/tables.json", "w"))
EOF
cat > "$TMPDIR_TEST/tables.omg" <<'EOF'
;;;omg
import "std/csv" as csv
import "std/json" as json
import "std/files" as files
alloc wrong := 0
for one in json.parse(read_file(args[1])) {
    alloc rows := []
    csv.each(one.file, proc(row) { append(rows, row) }, {delim: one.delim})
    if rows != one.rows or csv.parse(read_file(one.file), {delim: one.delim}) != one.rows {
        wrong += 1
        emit [one.file, rows, one.rows]
    }
    files.save(one.file, csv.stringify(one.rows, {delim: one.delim}) + "\n")
}
emit f"{wrong} wrong"
EOF
cat > "$TMPDIR_TEST/back.py" <<'EOF'
import csv, json, sys
wrong = 0
for one in json.load(open(sys.argv[1])):
    with open(one["file"], newline="", encoding="utf-8") as f:
        rows = [row or [""] for row in csv.reader(f, delimiter=one["delim"])]
    if rows != one["rows"]:
        wrong += 1
        print(one["file"], rows, one["rows"])
print(wrong, "wrong")
EOF
mkdir -p "$TMPDIR_TEST/tables"
python3 "$TMPDIR_TEST/tables.py" "$TMPDIR_TEST/tables"
assert_eq "std/csv reads what Python wrote" "0 wrong" \
    "$("$OMG_NATIVE" "$TMPDIR_TEST/tables.omg" "$TMPDIR_TEST/tables/tables.json" 2>&1 | tr -d '\r')"
assert_eq "Python reads what std/csv wrote" "0 wrong" \
    "$(python3 "$TMPDIR_TEST/back.py" "$TMPDIR_TEST/tables/tables.json" 2>&1 | tr -d '\r')"
