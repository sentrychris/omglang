# Workers: each is a process of its own (tools/browser/crew.omg). Part of tests/browser.sh: the server plays every
# site at $BR_PORT.

# `br_workers PAGE [OPTION]`: what a page says. The browser's own words about workers that it does not make are left out.
br_workers() {
    br_page ${2:-} --page-only --size 800x600 --proxy "http://127.0.0.1:$BR_PORT" "http://one.test/page/workers-$1.html" | grep -v '^No worker for '
}
while IFS='|' read -r br_name br_what; do
    assert_eq "$br_what" "$(tr -d '\r' < "tests/browser/want/js-workers-$br_name.txt")" "$(br_workers "$br_name")"
done <<'EOF'
make|workers are made, and what goes wrong in them is heard, as in Chromium
scope|the global object of a worker is that of Chromium, but for what this browser lacks, and nothing in it is a part of a page
talk|pages and workers talk: in order, with buffers, ports, pictures and files, to workers of workers, until terminate()
values|600 values made up at random arrive in workers and come back as in Chromium
load|scripts, modules and requests of workers, and what servers hear of them
rules|what the rules of a page, of its frames and of servers allow in workers
shared|the pages and workers of an origin have their blob: addresses and BroadcastChannels in common, and nobody else has
dropped|workers that no script holds any more are heard as long as they have something to say
many|a hundred workers at once, and eight that never end
EOF
assert_eq "... and the same while memory is collected at every chance" \
    "$(cat tests/browser/want/js-workers-make.txt tests/browser/want/js-workers-talk.txt tests/browser/want/js-workers-dropped.txt | tr -d '\r')" \
    "$(br_workers make --collect-always; br_workers talk --collect-always; br_workers dropped --collect-always)"

# `br_worker_page SCRIPT`: the address of a page with this script, which can say made(TEXT) for a worker
br_worker_page() {
    printf 'http://one.test/say/x?h=%s&b=%s' "$(br_quoted "Content-Type: text/html")" \
        "$(br_quoted "<title>Of workers</title><script>const made = s => new Worker(URL.createObjectURL(new Blob([s]))); $1</script>")"
}
assert_eq "more workers than there can be at once have their turn one after the other" "200 have answered" \
    "$(br_page --proxy "127.0.0.1:$BR_PORT" "$(br_worker_page 'let n = 0
for (let i = 0; i < 200; i++) made("postMessage(1); close()").onmessage = () => { if (++n === 200) console.log(n + " have answered") }')")"
assert_eq "terminate() ends one that would never end, and makes room for others" "160 were ended" \
    "$(br_page --proxy "127.0.0.1:$BR_PORT" "$(br_worker_page 'let n = 0
const next = () => { const w = made("postMessage(1); for (;;);"); w.onmessage = () => { w.terminate(); if (++n === 160) console.log(n + " were ended"); else if (n <= 156) next() } }
for (let i = 0; i < 4; i++) next()')")"
assert_eq "... and so does one that nobody holds and that has nothing left to do" "300 have answered" \
    "$(br_page --proxy "127.0.0.1:$BR_PORT" "$(br_worker_page 'let n = 0
for (let i = 0; i < 300; i++) { const w = made("onmessage = e => postMessage(e.data)"); w.onmessage = () => { if (++n === 300) console.log(n + " have answered") }; w.postMessage(i) }')")"
assert_eq "much at once arrives, both ways, and nothing of it is lost" "from there 30 in order: true
to there 30 in order: true
40000 small ones in order: true" \
    "$(br_page --proxy "127.0.0.1:$BR_PORT" "$(br_worker_page 'const size = 5e6
const w = made("onmessage = e => { if (e.data === 1) { for (let i = 0; i < 30; i++) { const b = new Uint8Array(5e6); b[0] = i; postMessage(b, [b.buffer]) } onmessage = more; let n = 0, good = true; function more(e) { if (e.data === 2) { postMessage([n, good]); n = 0; good = true; onmessage = last } else good = good && e.data[0] === n++ } let k = 0; function last(e) { if (e.data === \"end\") postMessage([k, good]); else good = good && e.data === k++ } } }")
let n = 0, good = true
w.onmessage = e => { good = good && e.data[0] === n
  if (n === 0) { const began = Date.now(); while (Date.now() - began < 1500); }
  if (++n === 30) { console.log("from there", n, "in order:", good)
    w.onmessage = e => { console.log("to there", e.data[0], "in order:", e.data[1])
      w.onmessage = e => { console.log(e.data[0], "small ones in order:", e.data[1]) }
      for (let i = 0; i < 40000; i++) w.postMessage(i); w.postMessage("end") }
    for (let i = 0; i < 30; i++) { const b = new Uint8Array(size); b[0] = i; w.postMessage(b, [b.buffer]) } w.postMessage(2) } }
w.postMessage(1)')")"

assert_eq "without a window a page has what its scripts have put into it, though a timer of theirs is an hour away" \
    "$(tr -d '\r' < tests/browser/want/js-settled.txt)" "$(br_page tests/browser/pages/js/settled.html)"

br_began=$SECONDS
br_c=$("$BR_W/browser" --dump --wait 500 --proxy "127.0.0.1:$BR_PORT" "$(br_worker_page 'made("for (;;);"); made("const all = []; for (;;) all.push(new Date)"); document.title = "It is shown"')" 2>&1 | tr -d '\r')
assert_contains "a picture or the text of a page does not wait for workers that never end" "<title>It is shown</title>" "$br_c"
if [ $((SECONDS - br_began)) -lt 15 ]; then pass "... not for long"; else fail "... not for long" "it took $((SECONDS - br_began)) seconds"; fi

if [ -r /proc/self/stat ]; then
    # `br_children PID`: how many processes that one has started which are still there
    br_children() { ps -A -o ppid= | grep -c "^ *$1\$"; }
    : > "$BR_W/left-alone"
    "$BR_W/browser" --console --dump --wait 20000 --proxy "127.0.0.1:$BR_PORT" "$(br_worker_page 'let n = 0; for (let i = 0; i < 3; i++) made("postMessage(1); for (;;);").onmessage = () => { if (++n === 3) console.log("all run") }')" > "$BR_W/left-alone" 2>&1 &
    br_pid=$!
    for br_c in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do grep -q "all run" "$BR_W/left-alone" && break; sleep 0.5; done
    br_all=$(ps -A -o pid=,ppid= | awk -v of=$br_pid '$2 == of { print $1 }')
    kill -9 $br_pid
    wait $br_pid 2>/dev/null
    for br_c in 1 2 3 4 5 6 7 8 9 10; do
        br_left=$(for br_n in $br_all; do [ -d /proc/$br_n ] && echo $br_n; done | wc -l | tr -d ' ')
        [ "$br_left" = 0 ] && break
        sleep 0.5
    done
    assert_eq "workers that never end do so when the browser is killed" "4 there were, 0 are left" "$(echo $br_all | wc -w | tr -d ' ') there were, $br_left are left"
fi

if declare -F br_at_window > /dev/null; then
    # COUNT, see workers.script
    cat > "$BR_W/count" <<EOF
#!/bin/sh
for i in 1 2 3 4 5 6 7 8 9 10; do
    n=\$(ps -A -o ppid= | grep -c "^ *\$(cat "$BR_W/window.pid")\\\$")
    [ \$n -le 2 ] && n=2 && break
    sleep 0.5
done
echo "\$((n - 2)) others" > "$BR_W/counted"
EOF
    chmod +x "$BR_W/count"
    rm -f "$BR_W/counted"
    assert_eq "a user goes on with a page while its workers run, and they end with it" "$(sed -n 's/^echo //p' tests/browser/workers.script)" "$(br_at_window workers start)"
fi
