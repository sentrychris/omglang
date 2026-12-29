# Pages and servers that want too much memory (tools/browser/memory.omg). Part of tests/browser.sh: the
# server plays every site at $BR_PORT, and lies.sh has the page that says whatever it is told to.

BR_LONG="The answer is larger than 268435456 bytes."
# `br_text OPTIONS... ADDRESS`: what is in the paragraphs of the page
br_text() { "$BR_W/browser" --dump "$@" 2>&1 | tr -d '\r' | sed -n 's/<style>.*<\/style>//; s/.*<\/h1>//; s/<[^>]*>/ /g; s/^ *//; s/ *$//; /./p'; }

# --- what was packed for the way. 2 MB stand for 300.
for br_how in gzip deflate; do
    assert_contains "an answer that is small ($br_how) and stands for more than the browser takes is refused" "$BR_LONG" "$(br_text "$BR_AT/much?300,$br_how,text/html")"
done
assert_eq "... and one that stands for less is not" "200 20000161 bytes" "$(br_page --proxy "http://127.0.0.1:$BR_PORT" "$(br_says one.test "<script>
fetch('/much?20,gzip,text/plain').then(r => r.text().then(t => console.log(r.status, t.length, 'bytes')))</script>")" | head -n 1)"
if [ -z "$OMG_WINDOWS" ]; then
    rm -rf "$BR_W/large"
    "$BR_W/browser" --dump --downloads "$BR_W/large" "$BR_AT/much?300,gzip,application/x-thing" >/dev/null 2>&1
    assert_eq "a file that is saved may be larger: it need not be in memory" "300000337" "$(cat "$BR_W/large"/* | wc -c | tr -d ' ')"
    rm -rf "$BR_W/large"
fi

assert_eq "a window remembers its last 50 places, and goes as far as a script says, as Chromium does" "50
#10 10 50" "$(br_page --proxy "http://127.0.0.1:$BR_PORT" "$(br_says one.test "<script>for (let i = 0; i < 60; i++) history.pushState(i, '', '#' + i);
console.log(history.length); onpopstate = e => console.log(location.hash, e.state, history.length); history.go(-50); history.go(-49)</script>")")"

# --- what a page takes itself. Only Linux and OMG OS say how much a program has.
if [ -r /proc/self/statm ]; then
    # (without the page's own script)
    br_greedy() { "$BR_W/browser" --console --memory "$1" --wait 6000 --dump "$REPO_ROOT/tests/browser/pages/greedy.html#$2" 2>&1 | sed '/^const what/,/^<\/script>/d; s/<style>.*<\/style>//'; }
    br_c=$(br_greedy 400 scripts)
    assert_contains "scripts that take too much memory are stopped" "Stopped the scripts of this page: they take too much memory" "$br_c"
    assert_contains "... and the page stays" "The page of the user" "$br_c"
    br_c=$(br_greedy 400 layout)
    assert_contains "a page that takes too much without a script is ended" "the script has come to its end" "$br_c"
    assert_contains "... and the window says why" "<p>This page took more memory than a page may have, and it was ended.</p>" "$br_c"
    br_c=$(br_greedy 400 frames)
    assert_contains "frames that take too much together are ended, the largest first" "browser: the page has ended (it takes too much memory)" "$br_c"
    assert_contains "... and the page around them stays" "The page of the user" "$br_c"

    "$BR_W/browser" --dump --wait 20000 "$(br_says one.test "<script>setInterval(() => 1, 10)</script>")" --proxy "http://127.0.0.1:$BR_PORT" > "$BR_W/starved" 2>&1 &
    br_pid=$!
    sleep 1
    # Pages have to go before other programs, and none can give itself more.
    br_c=$(pgrep -P $br_pid | head -n 1)
    assert_eq "when memory runs out the kernel ends pages first" "300" "$(cat "/proc/$br_c/oom_score_adj" 2>/dev/null)"
    assert_eq "the kernel gives the process of a page no more than its most" "yes" "$(awk '/^Max address space/ { print ($4 + 0 > 600000000 && $4 == $5 ? "yes" : $4 " " $5) }' "/proc/$br_c/limits")"
    pkill -KILL -P $br_pid
    wait $br_pid
    assert_contains "... and then the window says so" "This page was ended, probably because the computer had no memory left." "$(cat "$BR_W/starved")"

    # --- what a page makes the browser keep. It would need 3 GB for each of these.
    # `br_poor KILOBYTES STEPS`: what it says when it can have no more than that
    br_poor() { (ulimit -v $1; br_lies --script-limit 6000 "$(br_says one.test "$2")" | cut -c1-200 | grep '^browser' | head -n 1); }
    br_c=$(br_wish data false | sed 's/"mode": "no-cors"/"mode": "cors"/; s/"redirect": ""/"redirect": "follow"/; s/"credentials": ""/"credentials": "same-origin"/')
    assert_eq "a page that asks for more and more and takes nothing of it has to wait" "browser: the page has ended (it says nonsense)" \
        "$(br_poor 800000 "[[\"again\", 30, 0, \"ask\", 1, \"fetch\", \"http://one.test/much?100,gzip,text/plain\", $br_c], [\"again\", 1, 5000, \"status\", \"\"], [\"tell\", \"nonsense\"]]")"
    br_d=$(printf '%s' "$br_c" | sed 's/"method": "GET", "body": null/"method": "POST", "body": {"bytes": {"many": ["x", 50000000]}}/')
    assert_eq "... and one that wants to send that much is ended" "browser: the page has ended (it wants too much)" \
        "$(br_poor 2000000 "[[\"again\", 2, 0, \"ask\", 1, \"fetch\", \"http://one.test/much?100,gzip,text/plain\", $br_c], [\"again\", 60, 0, \"ask\", 1, \"fetch\", \"http://one.test/x\", $br_d]]")"
fi
