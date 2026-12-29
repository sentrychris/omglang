# std/sqlite: what happens where no library can be loaded, the same files with
# Python's sqlite3, several programs that write at once, and memory.

sqlite_dir="$TMPDIR_TEST/sqlite"
sqlite_data="$REPO_ROOT/tests/library/sqlite"
mkdir -p "$sqlite_dir"

cat > "$sqlite_dir/none.omg" <<OMG
;;;omg
import "std/sqlite" as sqlite
emit sqlite.quote_name("a")
try { emit sqlite.open(":memory:").value("SELECT 1") } except _: SystemError.NotFound { emit "SystemError.NotFound" }
try { emit length(sqlite.version()) > 4 } except _: SystemError.NotFound { emit "SystemError.NotFound" }
OMG
sqlite_refused='"a"
SystemError.NotFound
SystemError.NotFound'
if omg_linux; then
    assert_eq "std/sqlite on the VM: an error that can be caught" "$sqlite_refused" \
        "$("$OMG_NATIVE" --vm "$sqlite_dir/none.omg" 2>&1)"
fi
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$sqlite_dir/none.omg" "$sqlite_dir/none.js" >/dev/null 2>&1
    assert_eq "std/sqlite as JavaScript: the same" "$sqlite_refused" \
        "$(node "$sqlite_dir/none.js" 2>&1 | tr -d '\r')"
fi

if [ "$("$OMG_NATIVE" "$sqlite_dir/none.omg" 2>&1 | tr -d '\r')" = "$sqlite_refused" ]; then
    echo "  (std/sqlite was not tested: there is no SQLite here)"
    return 0
fi

if ! "$OMG_NATIVE" --build "$sqlite_data/exchange.omg" "$sqlite_dir/exchange" >"$sqlite_dir/log" 2>&1; then
    fail "std/sqlite: exchange.omg builds" "$(cat "$sqlite_dir/log")"
    return 0
fi

if omg_linux; then                      # it asks /proc
    assert_eq "std/sqlite: 5,000 rounds of queries, errors and transactions" "the memory stays" \
        "$("$sqlite_dir/exchange" many 5000 2>&1)"
fi

if ! python3 -c 'import sqlite3' >/dev/null 2>&1; then
    echo "  (not compared with Python: it has no sqlite3 here)"
    return 0
fi

# Each writes a file of random values, and both read both of them.
for sqlite_by in omg python; do
    sqlite_file="$sqlite_dir/$sqlite_by.db"
    if [ "$sqlite_by" = omg ]; then
        "$sqlite_dir/exchange" write "$sqlite_file" 7 1500
    else
        python3 "$sqlite_data/exchange.py" write "$sqlite_file" 7 1500
    fi > "$sqlite_dir/written" 2>&1
    "$sqlite_dir/exchange" read "$sqlite_file" 2>&1 | tr -d '\r' > "$sqlite_dir/omg.txt"
    python3 "$sqlite_data/exchange.py" read "$sqlite_file" 2>&1 | tr -d '\r' > "$sqlite_dir/python.txt"
    # The column a has no type, so it keeps what was written.
    sed -n 's/^\([0-9]*\) a /\1 /p' "$sqlite_dir/omg.txt" > "$sqlite_dir/kept"
    tr -d '\r' < "$sqlite_dir/written" > "$sqlite_dir/said"
    if [ "$(wc -l < "$sqlite_dir/omg.txt")" -ne 10500 ]; then
        fail "std/sqlite: a file written by $sqlite_by" "$(tail -n 3 "$sqlite_dir/written" "$sqlite_dir/omg.txt")"
    elif ! cmp -s "$sqlite_dir/said" "$sqlite_dir/kept"; then
        fail "std/sqlite: a file written by $sqlite_by" "$(diff "$sqlite_dir/said" "$sqlite_dir/kept" | head -n 6)"
    elif ! cmp -s "$sqlite_dir/omg.txt" "$sqlite_dir/python.txt"; then
        fail "std/sqlite: a file written by $sqlite_by" "$(diff "$sqlite_dir/omg.txt" "$sqlite_dir/python.txt" | head -n 6)"
    else
        pass "std/sqlite: a file written by $sqlite_by, and read by OMG and Python"
    fi
done

# Three programs add rows, each with the number after the largest. Two of them
# also want another journal, at the same moment.
sqlite_file="$sqlite_dir/numbers.db"
python3 -c 'import sqlite3, sys
sqlite3.connect(sys.argv[1]).execute("CREATE TABLE numbers (n, who)")' "$sqlite_file"
"$sqlite_dir/exchange" add "$sqlite_file" 100 >"$sqlite_dir/first" 2>&1 &
sqlite_first=$!
python3 "$sqlite_data/exchange.py" add "$sqlite_file" 100 >"$sqlite_dir/second" 2>&1 &
sqlite_second=$!
"$sqlite_dir/exchange" add "$sqlite_file" 100 >"$sqlite_dir/third" 2>&1
wait "$sqlite_first" "$sqlite_second"
assert_eq "std/sqlite: three programs write at once" "(300, 300, 300)" \
    "$(python3 -c 'import sqlite3, sys
print(sqlite3.connect(sys.argv[1]).execute("SELECT count(*), count(DISTINCT n), max(n) FROM numbers").fetchone())' "$sqlite_file" 2>&1 | tr -d '\r'; cat "$sqlite_dir/first" "$sqlite_dir/second" "$sqlite_dir/third")"
