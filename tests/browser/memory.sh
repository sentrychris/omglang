# What the browser in tools/browser still knows when it is started again.
# Part of tests/browser.sh: the browser is built, and the server plays
# every site at $BR_PORT.

BR_KEPT="$BR_W/kept"

# `br_site HOST HEADERS SCRIPT`: the address of a page there.
br_quoted() { printf '%s' "$1" | od -An -v -tx1 | tr -d ' \n' | sed 's/../%&/g'; }
br_site() {
    printf 'http://%s/say/1?h=%s&b=%s' "$1" "$(br_quoted "Content-Type: text/html$2")" \
        "$(br_quoted "<title>Page of $1</title><script>$3</script>")"
}
# `br_again OPTIONS... ADDRESS`: what the page says, with the folder of this test.
br_again() { br_page --wait 300 --proxy 127.0.0.1:$BR_PORT --profile "$BR_KEPT" "$@"; }

BR_KNOWN='console.log(document.cookie + " | " + JSON.stringify(localStorage) + " | " + JSON.stringify(sessionStorage))'
BR_NOW=$'\nSet-Cookie: login=ginger; Max-Age=3600; HttpOnly\nSet-Cookie: shown=1; Max-Age=3600\nSet-Cookie: visit=1'
br_first=$(br_site one.test "$BR_NOW" 'document.cookie = "js=2; max-age=100"
localStorage.a = "eins"; localStorage.setItem("b", "zwei\n\u00fc <b>"); localStorage.c = 3; localStorage.d = 4
delete localStorage.c; localStorage.removeItem("d"); sessionStorage.s = 1; '"$BR_KNOWN")
br_then=$(br_site one.test "" "$BR_KNOWN")

assert_eq "a page has its cookies and what it stored" \
    'shown=1; visit=1; js=2 | {"a":"eins","b":"zwei\nü <b>"} | {"s":"1"}' "$(br_again "$br_first")"
assert_eq "... and in the next run what was meant to last" \
    'shown=1; js=2 | {"a":"eins","b":"zwei\nü <b>"} | {}' "$(br_again "$br_then")"
# (the browser looks once a second whether others have changed something)
br_later() { br_again --wait 6000 "$(br_site "$1" "" "$2; setTimeout(() => { $3 }, 2500)")"; }
assert_eq "... and still has it a while later" '{"a":"1"} | {"b":"2"}' "$(br_later new.test \
    'localStorage.a = 1; sessionStorage.b = 2' 'console.log(JSON.stringify(localStorage) + " | " + JSON.stringify(sessionStorage))')"
br_known() { "$BR_W/browser" --dump --profile "${2:-$BR_W/two}" "$1" 2>&1 | tr -d '\r'; }
# `br_titled TITLE [FOLDER]`: a browser that runs beside the test is there when its history has the
# page with this title.
br_titled() {
    local i
    for ((i = 0; i < 60; i++)); do
        br_seen=$(br_known about:history "${2:-}" | sed 's/<p /\n&/g' | sed -n "s/.*>$1.*href=\"\(about:forget-page[^\"]*\)\".*/\1/p" | head -n 1)
        [ -z "$br_seen" ] || return 0
        sleep 0.1
    done
}
br_again --wait 20000 "$(br_site new.test "" 'document.title = "Waits for others"; sessionStorage.b = 3; const from = localStorage.length
const t = setInterval(() => { if (localStorage.length == from) { return }
clearInterval(t); console.log(from, JSON.stringify(localStorage) + " | " + JSON.stringify(sessionStorage)) }, 100)')" > "$BR_W/others.txt" &
br_pid=$!
br_titled "Waits for others" "$BR_KEPT"
br_again "$(br_site new.test "" 'localStorage.a = "other"; localStorage.c = 4')" > /dev/null
wait $br_pid
assert_eq "what another window of the same site changes there is there too" '1 {"a":"other","c":"4"} | {"b":"3"}' "$(cat "$BR_W/others.txt")"
br_again "$(br_site full.test "" 'for (let i = 0; i < 30; i++) { localStorage.removeItem("x"); localStorage.x = String(i % 10).repeat(500000) }')" > /dev/null
assert_eq "what is removed makes room" "500000 9" "$(br_again "$(br_site full.test "" 'console.log(localStorage.x.length, localStorage.x[0])')")"
curl -s -m 5 "$BR_AT/heard" >/dev/null 2>&1
br_again "$br_then" >/dev/null
assert_contains "... the cookies that scripts do not see go to the server" "login=ginger" "$(curl -s -m 5 "$BR_AT/heard" 2>&1)"
assert_eq "another site has nothing of it" ' | {} | {}' "$(br_again "$(br_site two.test "" "$BR_KNOWN")")"
assert_eq "a name above or below neither" ' | {} | {}
 | {} | {}' "$(br_again "$(br_site www.one.test "" "$BR_KNOWN")")
$(br_again "$(br_site test "" "$BR_KNOWN")")"

br_listed() { (cd "$BR_KEPT" && find . -type f -exec cksum {} + | LC_ALL=C sort); }
br_before=$(br_listed)
assert_eq "with --private a page finds nothing" ' | {} | {}' "$(br_again --private "$br_then")"
br_again --private "$br_first" >/dev/null
assert_eq "... and leaves nothing" "$br_before" "$(br_listed)"
if [ -z "$OMG_WINDOWS" ]; then
    assert_eq "nobody else can read it" "" "$(find "$BR_KEPT" ! -type d ! -perm 600 -o -type d ! -perm 700)"
    mkdir "$BR_W/open" "$BR_W/elsewhere" && chmod 777 "$BR_W/open" && ln -s elsewhere "$BR_W/link"
    "$BR_W/browser" --dump --proxy 127.0.0.1:$BR_PORT --profile "$BR_W/open" "$br_first" >/dev/null 2>&1
    assert_eq "... also when the folder was there and open to all" "" "$(find "$BR_W/open" ! -type d ! -perm 600 -o -type d ! -perm 700)"
    br_odd=$("$BR_W/browser" --dump --proxy 127.0.0.1:$BR_PORT --profile "$BR_W/link" "$br_first" 2>&1)
    assert_contains "a link that leads elsewhere is not followed" "nothing will be remembered" "$br_odd"
    assert_contains "... and the page comes all the same" "Page of one.test" "$br_odd"
    assert_eq "... with nothing written there" "" "$(ls -A "$BR_W/elsewhere")"
fi

# one browser waits for a cookie that another one gets
br_again --wait 8000 "$(br_site one.test "" 'const t = setInterval(() => { if (document.cookie.includes("other")) { console.log(document.cookie); clearInterval(t) } }, 20)')" \
    > "$BR_W/waits.txt" &
br_pid=$!
sleep 0.5
br_again "$(br_site one.test $'\nSet-Cookie: other=1; Max-Age=100\nSet-Cookie: js=; Max-Age=0' "")" >/dev/null
wait $br_pid
assert_eq "a login in one running browser is one in the other" "shown=1; other=1" "$(cat "$BR_W/waits.txt")"

# one waits with a login that ends with the browser, another one forgets everything
br_lives() { "$BR_W/browser" --console --dump --wait "$1" --proxy 127.0.0.1:$BR_PORT --profile "$BR_W/two" "$2" 2>&1 | tr -d '\r' | sed '/^<!DOCTYPE/,$d;/^<html>/,$d'; }
br_lives 8000 "$(br_site one.test $'\nSet-Cookie: ends=1\nSet-Cookie: stays=1; Max-Age=100' 'document.title = "Waits"; localStorage.a = 1; console.log(document.cookie)
const t = setInterval(() => { if (!document.cookie) { console.log("nothing", localStorage.length); clearInterval(t) } }, 20)')" \
    > "$BR_W/waits.txt" &
br_pid=$!
br_titled Waits
br_lives 0 about:forget-everything >/dev/null
wait $br_pid
assert_eq "to forget everything ends the logins in other running browsers too" "ends=1; stays=1
nothing 0" "$(cat "$BR_W/waits.txt")"

# A server replaces a lasting login with one that ends with the browser. All
# open windows have that, and the next run is not logged in. The page of one changes its title all the time, and is forgotten meanwhile.
br_lives 8000 "$(br_site one.test $'\nSet-Cookie: id=old; Max-Age=100' 'let n = 0; setInterval(() => { document.title = "Title " + n++ }, 50)
setTimeout(() => console.log(document.cookie), 7500)')" > "$BR_W/waits.txt" &
br_pid=$!
br_titled Title
br_lives 0 "$(br_site one.test $'\nSet-Cookie: id=new' 'console.log(document.cookie)')" > "$BR_W/new.txt"
br_known "$br_seen" >/dev/null
wait $br_pid
assert_eq "a login that does not last is there for all windows, until the last one is closed" "id=new
id=new
" "$(cat "$BR_W/new.txt" "$BR_W/waits.txt")
$(br_lives 0 "$(br_site one.test "" 'console.log(document.cookie)')")"
assert_eq "a page that was forgotten does not come back with a new title" "about:forget-page 0" \
    "${br_seen%%\?*} $(br_known about:history | grep -c '>Title')"

# One goes from site to site and comes back. In between somebody else removes
# what the first one had stored, because there was too much.
br_lives 4500 "$(br_site one.test "" "const step = new URLSearchParams(location.search).get('step') || 0
if (step == 0) { localStorage.a = 1; setTimeout(() => { location.href = 'http://two.test' + location.pathname + location.search + '&step=1' }, 1200) }
if (step == 1) setTimeout(() => { location.href = location.href.replace('two.test', 'one.test').replace('step=1', 'step=2') }, 2200)
if (step == 2) { localStorage.b = 2; console.log('back', localStorage.length) }")" > "$BR_W/waits.txt" &
br_pid=$!
for _ in $(seq 40); do
    grep -rq '"=a"' "$BR_W/two/storage" 2>/dev/null && break
    sleep 0.1
done
sleep 2.3
rm -rf "$BR_W/two/storage"/*
wait $br_pid
assert_eq "what a site stores after its folder was removed is kept" 'back 1
{"b":"2"}' "$(cat "$BR_W/waits.txt")
$(br_lives 0 "$(br_site one.test "" 'console.log(JSON.stringify(localStorage))')")"

if [ -z "$OMG_WINDOWS" ]; then
    # stopped by force in the middle of a page
    "$BR_W/browser" --dump --wait 20000 --proxy 127.0.0.1:$BR_PORT --profile "$BR_KEPT" \
        "$(br_site three.test $'\nSet-Cookie: sudden=1; Max-Age=100\nSet-Cookie: brief=1' 'localStorage.x = "kept"; setInterval(() => {}, 100)')" >/dev/null 2>&1 &
    br_pid=$!
    for _ in $(seq 100); do
        grep -q brief "$BR_KEPT"/cookies.* && grep -rq kept "$BR_KEPT/storage" && break
        sleep 0.1
    done
    kill -9 $br_pid
    wait $br_pid 2>/dev/null
    # who starts it again at once goes on, also with what ends with the browser
    br_then3=$(br_site three.test "" "$BR_KNOWN")
    assert_eq "what a browser knew that was stopped by force" 'sudden=1; brief=1 | {"x":"kept"} | {}
sudden=1; brief=1 | {"x":"kept"} | {}' "$(br_again "$br_then3")
$(br_again "$br_then3")"
    br silent "$BR_KEPT/"
    assert_eq "... and later, when it does not count as open any more" 'sudden=1 | {"x":"kept"} | {}' "$(br_again "$br_then3")"
fi

# 5 MiB for each origin, names and values together
assert_eq "a page cannot store without end" 'QuotaExceededError 5242880 5242880' "$(br_again "$(br_site big.test "" '
localStorage.k = "x".repeat(5242879)
try { localStorage.l = "" } catch (e) { console.log(e.name, localStorage.k.length + 1, 5 * 1024 * 1024) }')")"
assert_eq "... and has all of that in the next run" '5242879 1' \
    "$(br_again "$(br_site big.test "" 'console.log(localStorage.k.length, localStorage.length)')")"

assert_eq "... nor with names that come and go" "0" "$(br_again "$(br_site gone.test "" '
for (let i = 0; i < 20; i++) { const k = i + "x".repeat(1000000); localStorage.setItem(k, ""); localStorage.removeItem(k) }
console.log(localStorage.length)')")"
# (one that is there when the browser writes down what is new, once a second, can be left)
br_c=$(cat $(grep -rl 'gone\.test' "$BR_KEPT/storage") | grep -c 'xxx')
assert_eq "... which leave next to nothing on the disk" "yes" "$([ "$br_c" -le 3 ] && echo yes || echo "$br_c of them")"

# Somebody with any number of names: when they have too much it is their own
# that goes, and not what others stored long before.
br_fill() { br_again "$(br_site "$1.evil.test" "" "localStorage.name = '$1'")" >/dev/null; }
for br_c in a1 a2; do
    br_fill $br_c
    head -c 30000000 /dev/zero >> "$(grep -rl "\"$br_c\"" "$BR_KEPT/storage")"
done
br_fill a3
assert_eq "an owner with many names cannot push others out" "a2 a3 eins" \
    "$(grep -rhao '"a[123]"\|"eins"' "$BR_KEPT/storage" | sort -u | tr -d '"' | tr '\n' ' ' | sed 's/ $//')"
rm -f $(grep -rl '"a2"' "$BR_KEPT/storage")

# --- the history ---

br_history() { "$BR_W/browser" --dump --profile "$BR_KEPT" "$@" 2>&1 | tr -d '\r'; }
br_again "$(printf 'http://odd.test/say/1?h=%s&b=%s' "$(br_quoted 'Content-Type: text/html')" \
    "$(br_quoted '<title>"&lt;script>alert(1)&lt;/script>&amp;lt;</title>')")" >/dev/null
br_seen=$(br_history about:history)
assert_contains "the history has the pages" ">Page of one.test</a>" "$br_seen"
assert_contains "... and what they say of themselves is only text" '>"&lt;script&gt;alert(1)&lt;/script&gt;&amp;lt;</a>' "$br_seen"
assert_eq "... no page of the browser itself, and none that did not come" "" \
    "$(br_again http://127.0.0.1:1/nobody >/dev/null; br_history about:history | grep -o '="about:history\|nobody')"

# a page that wants the user to lose everything
assert_eq "no page leads to the pages of the browser itself" "href
assign
replace
link
form
post
open
history
forget
state: SecurityError
still at /page/forget.html, here=1" "$(br_again --wait 3000 http://one.test/page/forget.html)"

br_history "about:forget-page?$(br_quoted "http://one.test/page/forget.html")" >/dev/null
br_seen=$(br_history about:history)
assert_eq "one page is forgotten" "1 0" \
    "$(printf '%s' "$br_seen" | grep -c 'Page of big\.test') $(printf '%s' "$br_seen" | grep -c 'forget\.html')"
# The files that have it go five minutes later, in case that the new one
# does not reach the disk. When it was made is in its name.
# (An older one that has all of the ones before keeps its name: the new one speaks of it.)
br_c=$(grep -l '\[0,{' "$BR_KEPT"/visits.* | tail -n 1)
br_name=${br_c##*/visits.}
mv "$br_c" "$BR_KEPT/visits.$(printf '%016d' $((10#${br_name%%-*} - 400000)))-${br_name#*-}"
br_history about:history >/dev/null
assert_eq "... and some minutes later out of the files" "0" "$(grep -rl 'page/forget\.html' "$BR_KEPT" | wc -l | tr -d ' ')"

assert_eq "a page that goes on by itself is replaced by where it goes, unless it was there before" \
    '[true,false,true,true,null] [["https://b.test/r","R2"],["https://a.test/p","P"]]' "$(br history "$BR_W/history")"

# a script can go to very many addresses in no time
br_again "$(br_site flood.test "" 'for (let i = 0; i < 6000; i++) { history.pushState(0, "", "?" + i); document.title = "Flood " + i }')" >/dev/null
assert_eq "a script does not fill the history" "1" "$(br_history about:history | grep -o '<a href="http://flood\.test' | wc -l | tr -d ' ')"
# ... nor by going there, from name to name; one that goes on at once counts
# as where it ends
br_again --wait 2500 "$(br_site w0.flood.test "" "const n = +new URLSearchParams(location.search).get('n')
if (n < 40) location.href = 'http://w' + (n + 1) % 9 + '.flood.test' + location.pathname + location.search.replace(/&n=.*/, '') + '&n=' + (n + 1)
else console.log('there')")" >/dev/null
br_c=$(br_history about:history | grep -o '<a href="http://[a-z0-9.]*flood\.test' | wc -l | tr -d ' ')
# (the one of before, and at most two for all of these: a slow machine needs more than ten seconds for
# the forty, and what a page does by itself after ten seconds counts as one more, but no more than one)
assert_eq "... nor by going from page to page" "yes" "$([ "$br_c" = 2 ] || [ "$br_c" = 3 ] && echo yes || echo "$br_c of them")"
assert_contains "... and does not push others out" "Page of big.test" "$(br_history about:history)"
br_history about:forget-everything >/dev/null
assert_eq "everything is forgotten" " | {} | {}" "$(br_again "$br_then")"
br_history "about:forget-everything" >/dev/null
assert_eq "... and not on the disk either" "" \
    "$(grep -rlE 'one\.test|three\.test|odd\.test|ginger|zwei|xxx' "$BR_KEPT")"

# --- a user at a window ---

if [ "$(omg_default_target)" = linux-x64 ]; then
    "$OMG_NATIVE" --build tools/desktop/server/server.omg "$BR_W/desk" >/dev/null 2>&1
    mkdir -p "$BR_W/home" "$BR_W/run"
    printf '#!/bin/sh\necho $$ > "%s/window.pid"\nexec "%s/browser" --proxy 127.0.0.1:%s "$@"\n' "$BR_W" "$BR_W" $BR_PORT > "$BR_W/start"
    printf '#!/bin/sh\nexec kill "$(cat "%s/window.pid")"\n' "$BR_W" > "$BR_W/stop"
    printf '#!/bin/sh\nexec pkill -n -P "$(cat "%s/window.pid")"\n' "$BR_W" > "$BR_W/spare"
    chmod +x "$BR_W/start" "$BR_W/stop" "$BR_W/spare"
    sed -e "s|START|$BR_W/start|" -e "s|STOP|$BR_W/stop|" -e "s|SPARE|$BR_W/spare|" tests/browser/memory.script > "$BR_W/window.script"
    assert_eq "the history, what the address field offers, and private windows" "found by its title
the history
found by its address
FFFFFF
nothing is found any more
stopped when asked to
a private window
everything is forgotten in this window too
the next page comes all the same" "$(env -u XDG_DATA_HOME HOME="$BR_W/home" XDG_CONFIG_HOME=/nowhere XDG_RUNTIME_DIR="$BR_W/run" \
        OMG_FONTS="$REPO_ROOT/tools/draw/fonts" "$BR_W/desk" --size 1100x760 --script "$BR_W/window.script" 2>&1 | grep -v '^DISPLAY=')"
    assert_eq "... in the user's own folder, which has the page that came last" "1 0" \
        "$(cat "$BR_W/home/.local/share/omg/browser"/visits.* | grep -c 'two\.test') $(cat "$BR_W/home/.local/share/omg/browser"/* 2>/dev/null | grep -c 'one\.test')"
else
    echo "  (windows not tested: the window server runs on Linux only)"
fi
