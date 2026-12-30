# std/log and the world around it: streams that are gone, full disks, files that
# somebody moves away, several programs with one file.

cat > "$TMPDIR_TEST/log.omg" <<'EOF'
;;;omg
import "std/log" as log
alloc how := args[1]
alloc to := args[2]
if how == "many" {
    log.setup({to: to, format: "json", fields: {who: args[3]}})
    for i in 0..5000 { log.info("line", {i: i, text: list_join(list_repeat("ä", i % 90), "")}) }
} elif how == "moved" {
    log.setup({to: to, time: false})
    log.info("one")
    alloc till := time_ms() + 10000
    # Whoever tests has moved the file: a new one is there after a second at most.
    loop file_exists(to) and time_ms() < till { sleep_ms(10) }
    loop not file_exists(to) and time_ms() < till {
        sleep_ms(50)
        log.info("more")
    }
    log.info("last")
} else {
    if to != "-" { log.setup({to: to, time: false}) } else { log.setup({time: false}) }
    for i in 0..3 { log.info("line", {i: i}) }
    emit "went on"
}
EOF

library_log() {
    local way="$1" said
    shift
    said=$("$@" plain - 2>&1 >/dev/null | tr -d '\r' | tr '\n' '|')
    assert_eq "std/log, $way: to the errors" "INFO  line i=0|INFO  line i=1|INFO  line i=2|" "$said"
    if [ -z "$OMG_WINDOWS" ]; then
        assert_eq "std/log, $way: without a stream for errors" "went on" "$("$@" plain - 2>&-)"
        rm -f "$TMPDIR_TEST/moved.log" "$TMPDIR_TEST/moved.old"
        "$@" moved "$TMPDIR_TEST/moved.log" > "$TMPDIR_TEST/moved.said" 2>&1 &
        local pid=$! turns=0
        until [ -s "$TMPDIR_TEST/moved.log" ] || [ $((turns += 1)) -gt 400 ]; do sleep 0.05; done
        mv "$TMPDIR_TEST/moved.log" "$TMPDIR_TEST/moved.old"
        wait "$pid"
        assert_eq "std/log, $way: a file that was moved away" "INFO  one / INFO  last /" \
            "$(head -n 1 "$TMPDIR_TEST/moved.old") / $(tail -n 1 "$TMPDIR_TEST/moved.log") /$(cat "$TMPDIR_TEST/moved.said")"
    fi
    # Git Bash has one that no Windows program sees.
    if [ -c /dev/full ] && [ -z "$OMG_WINDOWS" ]; then
        said=$("$@" plain /dev/full 2>"$TMPDIR_TEST/full.said")
        assert_eq "std/log, $way: a full disk" "went on, 1" "$said, $(grep -c '^std/log: .*Full' "$TMPDIR_TEST/full.said")"
    fi
}
library_log run "$OMG_NATIVE" "$TMPDIR_TEST/log.omg"
library_log vm "$OMG_NATIVE" --vm "$TMPDIR_TEST/log.omg"
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/log.omg" "$TMPDIR_TEST/log.js"
    library_log js node "$TMPDIR_TEST/log.js"
fi

# When nobody reads any more, the program goes on.
if [ -z "$OMG_WINDOWS" ]; then
    cat > "$TMPDIR_TEST/pipe.omg" <<'EOF'
;;;omg
import "std/log" as log
# Some systems for tests start programs that ignore it already.
signal_action("PIPE", "default")
for i in 0..4 {
    log.info("line", {n: i})
    sleep_ms(50)
}
print("went on, " + signal_action("PIPE"))
EOF
    for library_vm in "" --vm; do
        "$OMG_NATIVE" $library_vm "$TMPDIR_TEST/pipe.omg" 2>&1 > "$TMPDIR_TEST/pipe.said" | head -n 1 > /dev/null
        assert_eq "std/log: whoever reads the log has ended${library_vm:+ ($library_vm)}" "went on, default" "$(cat "$TMPDIR_TEST/pipe.said")"
    done
fi

# Four programs that write to one file at once: each line stays whole.
rm -f "$TMPDIR_TEST/many.log"
for library_who in a b c d; do
    "$OMG_NATIVE" "$TMPDIR_TEST/log.omg" many "$TMPDIR_TEST/many.log" "$library_who" &
done
wait
if command -v python3 >/dev/null 2>&1; then
    assert_eq "std/log: four programs and one file" "20000 4" "$(python3 - "$TMPDIR_TEST/many.log" <<'EOF' | tr -d '\r'
import json, sys
count, last = 0, {}
for line in open(sys.argv[1], encoding="utf-8"):
    one = json.loads(line)
    assert one["i"] == last.get(one["who"], -1) + 1 and one["text"] == "ä" * (one["i"] % 90), line
    last[one["who"]] = one["i"]
    count += 1
print(count, len(last))
EOF
)"
fi
