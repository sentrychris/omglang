# The databases that pages keep (IndexedDB), when several windows use them, when the
# browser is started again, and when somebody kills it. Part of tests/browser.sh: the browser is
# built, and the server plays every site at $BR_PORT.

BR_SHELF="$BR_W/stored"
# `br_shelf OPTIONS... ADDRESS`: what the page says, with the folder of this test.
br_shelf() { br_page --wait 20000 --proxy 127.0.0.1:$BR_PORT --profile "$BR_SHELF" "$@"; }
BR_MADE=http://one.test/page/indexed-random.html

br_built shelves
assert_contains "rows, transactions that are undone, tapes that are spoiled and pages that say anything, by chance" ": 0 wrong" "$("$BR_W/shelves" "$BR_W/parts" 2>&1)"

assert_eq "160 programs of transactions, cursors, ranges and upgrades by chance, on the disk, as in Chromium" \
    "$(tr -d '\r' < tests/browser/want/js-indexed-random.txt)" "$(br_shelf "$BR_MADE?keep=1")"
assert_eq "... and what is left of them when the browser is started again, as in Chromium" \
    "$(tr -d '\r' < tests/browser/want/js-indexed-again.txt)" "$(br_shelf "$BR_MADE?again=1")"
assert_eq "... 15 of them when memory is collected at every chance, too" "$(br_shelf "$BR_MADE?seed=1&count=15")" "$(br_shelf --collect-always "$BR_MADE?seed=1&count=15")"
br_listed_shelf() { (cd "$BR_SHELF/databases" && find . -name '*.db' -exec cksum {} + | LC_ALL=C sort); }
br_before=$(br_listed_shelf)
assert_eq "with --private a page finds nothing of it, and leaves nothing" \
    "$(tr -d '\r' < tests/browser/want/js-indexed-random.txt)" "$(br_shelf --private "$BR_MADE?keep=1")"
assert_eq "... not a byte is another one" "$br_before" "$(br_listed_shelf)"
if [ -z "$OMG_WINDOWS" ]; then
    assert_eq "nobody else can read them" "" "$(find "$BR_SHELF" ! -type d ! -perm 600 -o -type d ! -perm 700)"
fi
# ("last" removes them)
br_shelf "$BR_MADE?again=last" > /dev/null
assert_eq "of a site that has removed its databases nothing is left" "" "$(cd "$BR_SHELF/databases" && find . -type d ! -name .)"

for br_c in a b; do br_shelf "http://one.test/page/indexed-two.html?$br_c" > "$BR_W/two-$br_c" & done
wait $(jobs -p | grep -v "^$BR_PID\$")
assert_eq "two windows with the same database: another version, 200 transactions, one that aborts, as in Chromium" \
    "$(tr -d '\r' < tests/browser/want/js-indexed-two.txt)" "$(cat "$BR_W/two-a" "$BR_W/two-b")"
assert_eq "values go in until a site has what it may have" "13 abort QuotaExceededError: The current transaction exceeded its quota limitations. 13 52 of 52
complete 0 of 52
complete 4 of 52
abort QuotaExceededError: The current transaction exceeded its quota limitations. 1 4 of 52
AbortError: Version change transaction was aborted in upgradeneeded event handler.
0 0 of 52" "$(br_shelf http://127.0.0.1:$BR_PORT/page/indexed-full.html)"

# How often a page was there, in a database of its own, said to the window around it. What is expected
# is what Chromium says where it keeps frames of other sites apart (Playwright turns that off).
br_times='const o = indexedDB.open("times", 1); o.onupgradeneeded = () => o.result.createObjectStore("s")
o.onsuccess = () => { const t = o.result.transaction("s", "readwrite"), s = t.objectStore("s"); let n; s.get(1).onsuccess = e => { n = (e.target.result || 0) + 1; s.put(n, 1) }; t.oncomplete = () => { SAY(location.host + " " + n); o.result.close() } }'
br_alone() { br_shelf "$(br_site "$1" "" "${br_times//SAY/console.log}")"; }
br_in() {
    br_c=$(br_site "$2" "" "${br_times//SAY/(x => top.postMessage(x, \"*\"))}")
    br_shelf "$(br_site "$1" "" "onmessage = e => console.log(\"in $1: \" + e.data); document.write(\"<iframe src='$br_c'></iframe>\")")"
}
assert_eq "a frame of another site has databases apart, by the site of the window, as in Chrome" "two.test 1
in one.test: two.test 1
in one.test: two.test 2
in three.test: two.test 1
two.test 2
in two.test: two.test 3
in two.test: www.two.test 1
in one.test: one.test 1
one.test 2
in www.one.test: two.test 3" "$(br_alone two.test; br_in one.test two.test; br_in one.test two.test; br_in three.test two.test; br_alone two.test
        br_in two.test two.test; br_in two.test www.two.test; br_in one.test one.test; br_alone one.test; br_in www.one.test two.test)"

if [ -z "$OMG_WINDOWS" ]; then
    touch -t "$(date -d '390 days ago' +%Y%m%d%H%M 2>/dev/null || date -v-390d +%Y%m%d%H%M)" "$BR_SHELF"/databases/*/origin
    assert_eq "what was used a year ago is still there" "one.test 3" "$(br_alone one.test)"
    touch -t "$(date -d '401 days ago' +%Y%m%d%H%M 2>/dev/null || date -v-401d +%Y%m%d%H%M)" "$BR_SHELF"/databases/*/origin
    br_shelf about:blank > /dev/null
    assert_eq "... and goes a month later" "" "$(cd "$BR_SHELF/databases" && find . -type d ! -name .)"
fi

# One goes on using a database while another one forgets everything, or while somebody kills the keeper
br_open=$(br_site one.test "" 'const alive = setInterval(() => {}, 50), o = indexedDB.open("d", 1); o.onupgradeneeded = () => o.result.createObjectStore("s")
o.onsuccess = () => { const d = o.result; console.log("open"); d.onclose = e => { console.log("close", e.target == d, e.bubbles); try { d.transaction("s") } catch (e) { console.log(e.name) }
const q = indexedDB.open("d"); q.onupgradeneeded = e => console.log("upgradeneeded", e.oldVersion, e.newVersion); q.onsuccess = () => { console.log(q.result.version, q.result.objectStoreNames.length); clearInterval(alive) } } }')
# `br_during COMMAND...`: what this page says when the command runs while it has its database open
br_during() {
    br_shelf "$br_open" > "$BR_W/closed" &
    br_pid=$!
    br_tries=0
    while [ $br_tries -lt 50 ] && [ -z "$(find "$BR_SHELF/databases" -name '*.db')" ]; do sleep 0.1; br_tries=$((br_tries + 1)); done
    sleep 0.3
    "$@" > /dev/null
    wait $br_pid
    cat "$BR_W/closed"
}
assert_eq "to forget everything closes databases that are open, and leaves nothing of them" "open
close true false
InvalidStateError
upgradeneeded 0 1
1 0" "$(br_during br_shelf about:forget-everything)"
if [ -z "$OMG_WINDOWS" ]; then
    br_shelf about:forget-everything > /dev/null
    assert_eq "when the keeper is killed they are closed too, another one comes, and all is there" "open
close true false
InvalidStateError
1 1" "$(br_during pkill -9 -f -- "--databases $BR_SHELF/")"
fi

# `br_look`: what the last of the transactions left, and whether that is whole
br_look() { br_shelf http://one.test/page/indexed-killed.html?look; }
if [ -z "$OMG_WINDOWS" ]; then
    # Three windows write as fast as they can; one after the other is killed, and between them who keeps the databases.
    # What a page was told is complete has to be there, and nothing of what is not.
    br_bad=""
    br_last=0
    for br_c in 1 2 3 4 5 6; do
        br_all=""
        for br_d in 1 2 3; do
            "$BR_W/browser" --console --dump --wait 20000 --proxy 127.0.0.1:$BR_PORT --profile "$BR_SHELF" http://one.test/page/indexed-killed.html?write > "$BR_W/killed-$br_d" 2>&1 &
            br_all="$br_all $!"
        done
        # (braces, because the shell says who was killed)
        {
            for br_pid in $br_all; do
                sleep "0.$((RANDOM % 4))$((RANDOM % 10))"
                [ $((RANDOM % 2)) = 0 ] && pkill -9 -f -- "--databases $BR_SHELF/"
                sleep "0.$((RANDOM % 2))$((RANDOM % 10))"
                kill -9 "$br_pid"
            done
            wait $br_all
        } 2> /dev/null
        br_done=$(cat "$BR_W"/killed-? | sed -n 's/^done \([0-9]*\)$/\1/p' | sort -n)
        br_there=$(br_look)
        br_now=$(echo "$br_there" | sed -n 's/^last //p')
        br_most=$(echo "$br_done" | tail -n 1)
        [ "$(echo "$br_there" | sed -n 's/^[a-z]* //p' | head -n 1)" = "all well" ] || br_bad="$br_bad [$br_c: $br_there]"
        [ "${br_now:-0}" -ge "${br_most:-0}" ] && [ "${br_now:-0}" -ge "$br_last" ] || br_bad="$br_bad [$br_c: $br_most was complete, $br_now is there]"
        [ -z "$(echo "$br_done" | uniq -d)" ] || br_bad="$br_bad [$br_c: two windows wrote the same]"
        br_last=${br_now:-0}
    done
    assert_eq "windows and the keeper of the databases are killed while they write: whole transactions are there" "" "$br_bad"
    assert_eq "... and there were some" "yes" "$([ "$br_last" -gt 20 ] && echo yes || echo "only $br_last")"
    sleep 0.3
    assert_eq "no keeper is left when the last window has gone" "" "$(pgrep -f -- "--databases $BR_SHELF/")"
fi

# Files that are cut off, or have something else in them, or in the middle, are what they were before that place
br_c=$(find "$BR_SHELF/databases" -name '*.db' | head -n 1)
if [ -n "$br_c" ]; then
    cp "$br_c" "$BR_W/whole.db"
    br_size=$(wc -c < "$BR_W/whole.db")
    br_bad=""
    for br_d in 0 1 11 20 100 $((br_size / 2)) $((br_size * 3 / 4)) $((br_size - 40)) $((br_size - 1)); do
        head -c "$br_d" "$BR_W/whole.db" > "$br_c"
        br_there=$(br_look | head -n 1)
        [ "${br_there#* }" = "all well" ] || br_bad="$br_bad [cut at $br_d: $br_there]"
        { head -c "$br_d" "$BR_W/whole.db"; echo "something else"; tail -c "+$((br_d + 16))" "$BR_W/whole.db"; } > "$br_c"
        br_there=$(br_look | head -n 1)
        [ "${br_there#* }" = "all well" ] || br_bad="$br_bad [spoiled at $br_d: $br_there]"
    done
    cp "$BR_W/whole.db" "$br_c"
    assert_eq "files that are cut off or spoiled are what they were before that place" " some all well" "$br_bad $(br_look | head -n 1)"
    { printf 'omg-shelf 2\n'; tail -c +13 "$BR_W/whole.db"; } > "$br_c"
    assert_eq "... and one of a later browser is left as it is" "failed UnknownError: Internal error opening backing store for indexedDB.open. $(cksum < "$br_c")" \
        "$(br_look) $(cksum < "$br_c")"
fi
