# The programs in examples/ that somebody could use and that want to be told what
# with. The suites `manual` and `sanitize` run them.
USEFUL="access_log duplicates flashcards habits site"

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
        head -c 4 "$work/habits.png" | tail -c 3
        echo
    } 2>&1 | tr -d '\r' | sed "s|$work|WORK|g" > "$work/out"
    diff tests/fixtures/examples.expected "$work/out"
}
