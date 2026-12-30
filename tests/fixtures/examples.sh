# The programs in examples/ that somebody could use and that want to be told what
# with. The suites `manual` and `sanitize` run them.
USEFUL="access_log duplicates flashcards habits site talk"

# useful DIR COMMAND...: run them all with this command, with their files in DIR,
# and compare with tests/fixtures/examples.expected.
useful() {
    local work="$1"
    shift
    mkdir -p "$work/files/deep"
    printf 'the same' > "$work/files/a.txt"
    printf 'the same' > "$work/files/deep/b.txt"
    printf 'the sama' > "$work/files/c.txt"
    printf 'water,el agua / agua\n' > "$work/words.csv"
    {
        "$@" examples/access_log.omg examples/data/access_log.txt --most 3
        "$@" examples/access_log.omg - --day 2026-12-28 --most 1 < examples/data/access_log.txt
        "$@" examples/access_log.omg nothing.txt
        "$@" examples/duplicates.omg "$work/files"
        "$@" examples/duplicates.omg "$work/files" --names "c*"
        "$@" examples/site.omg examples/data/site "$work/site" --name Bread
        cat "$work/site/index.html" "$work/site/loaf.html" "$work/site/trouble.html"
        printf 'wine\nAGUA\n' | "$@" examples/flashcards.omg "$work/words.csv"
        printf 'agua\n' | "$@" examples/flashcards.omg "$work/words.csv"
        "$@" examples/flashcards.omg "$work/words.csv" < /dev/null
        printf '{"Read": ["2026-12-28", "2026-12-27", "2026-12-25"], "Rest": []}' > "$work/habits.json"
        "$@" examples/habits.omg --file "$work/habits.json" --today 2026-12-29 --picture "$work/habits.png"
        od -An -c -j1 -N3 "$work/habits.png"
        local port=$((20000 + $$ % 10000 + RANDOM % 20000)) room tries
        "$@" examples/talk.omg --room --port "$port" > "$work/room" 2>&1 &
        room=$!
        for tries in 1 2 3 4 5 6 7 8 9 10; do
            [ -s "$work/room" ] && break
            sleep 1
        done
        { sleep 1; printf 'is anybody here?\n'; sleep 2; } | "$@" examples/talk.omg Ada --port "$port"
        kill "$room"
        wait "$room" 2>/dev/null
        tail -n +2 "$work/room"
    } 2>&1 | tr -d '\r' | sed "s|$work|WORK|g" > "$work/out"
    diff tests/fixtures/examples.expected "$work/out"
}
