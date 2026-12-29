# What a page gets when its process no longer does what tools/browser/page.omg
# says, but what somebody else wants. Part of tests/browser.sh: the server plays
# every site at $BR_PORT. The pages are lists of what to say (liar.omg), and what
# has to come of it stands beside them.

BR_LIES=tests/browser/pages/js/lies
br_built liar
br_built noise

assert_eq "a line can be told anything" "all of it was read" "$("$BR_W/noise" 1 200000 2>&1 | tr -d '\r')"

assert_eq "on Windows, where a page comes in through a port, nobody else does" "strangers stay outside
[[\"to the browser\"]] [[\"to the page\"]]
who comes later finds no door
a stranger hears 0 bytes
a stranger hears 0 bytes
a stranger hears 0 bytes
a page that never came is given up: true" "$(br door)"

assert_contains "an address can come from the standard input, where others cannot read it" "<title>Rules and scripts</title>" "$(printf '%s\n' "$REPO_ROOT/tests/browser/pages/js/rules.html" | "$BR_W/browser" --dump - 2>&1)"

br_lies() { "$BR_W/liar" --proxy "http://127.0.0.1:$BR_PORT" --console --dump "$@" 2>&1 | tr -d '\r' | sed '/^$/d'; }

br_locked=$("$BR_W/browser" --verbose --dump about:blank 2>&1 | tr -d '\r' | grep 'locked in')
if [ -z "$OMG_WINDOWS" ]; then
    assert_eq "a page has given up its rights" "the page is locked in" "$br_locked"
    assert_eq "... it has no way to files, programs and the network" "$(cat $BR_LIES/rights.expected)" "$(br_lies http://one.test/page/lies/rights.html)"
else
    assert_contains "on Windows nobody claims that a page is locked in" "the page is not locked in" "$br_locked"
fi
assert_eq "nor does the browser get it a file" "$(cat $BR_LIES/files.expected)" "$(br_lies http://one.test/page/lies/files.html)"
# (one that opens a file which is there: Windows has no /etc/passwd)
br_c=/etc/passwd
if [ -n "$OMG_WINDOWS" ]; then
    br_c=/$BR_W/passwd
    echo "nobody's" > "$BR_W/passwd"
fi
sed "s|/etc/passwd|$br_c|" $BR_LIES/files.html > "$BR_W/files.html"
assert_eq "... not even a page that is one, when it is not a picture or the like" "$(sed 's/ 0 error pages from .*/ 0 error this file is nothing that a page is made of {} []/
    /^data/s/this file .* of {/scripts have no way to the files of this computer {/' $BR_LIES/files.expected)" "$(br_lies "$BR_W/files.html" | sed "s|$br_c|/etc/passwd|")"
curl -s -m 5 "$BR_AT/heard" > /dev/null 2>&1
assert_eq "it hears nothing from another site that this does not want, and cannot ask as somebody else" "$(cat $BR_LIES/others.expected)" "$(br_lies http://one.test/page/lies/others.html)"
assert_eq "a page in a frame has a say about itself and its own frames, and about nothing else in the window" "$(cat $BR_LIES/frames.expected)" "$(br_lies http://one.test/page/lies/frames.html)"
assert_eq "it cannot call itself another site, and leads only where a link could" "$(cat $BR_LIES/moves.expected)" "$(br_lies http://one.test/page/lies/moves.html)"

# `br_lie STEPS`: what the browser says first about a page that has just these
br_lie() { br_lies "http://one.test/say/x?h=$(br_quoted "Content-Type: text/html")&b=$(br_quoted "[$1, [\"tell\", \"log\", \"log\", \"it goes on\"]]")" | head -n 1; }
while IFS= read -r br_c; do
    printf '%s: %s\n' "$br_c" "$(br_lie "$br_c")"
done < $BR_LIES/nonsense.txt > "$BR_W/nonsense"
assert_eq "what makes no sense is the end of the page, and not of the browser" "$(cat $BR_LIES/nonsense.expected)" "$(cat "$BR_W/nonsense")"
# Memory for its picture is there until somebody says that nobody needs it any more, and
# macOS has 4 MB for all programs. A page says so itself, but this one does not.
if [ -r /proc/sysvipc/shm ]; then
    "$BR_W/liar" --dump about:blank > /dev/null 2>&1 &
    br_pid=$!
    wait $br_pid
    # the process of the page may end a moment after the browser, and has it until then
    for br_c in $(seq 50); do
        br_left=$(awk -v by=$br_pid '$5 == by' /proc/sysvipc/shm)
        [ -n "$br_left" ] || break
        sleep 0.1
    done
    assert_eq "... and leaves no memory behind" "" "$br_left"
fi
# `br_says HOST STEPS`: the address of a page with these
br_says() { printf 'http://%s/say/x?h=%s&b=%s' "$1" "$(br_quoted "Content-Type: text/html")" "$(br_quoted "$2")"; }
# `br_wish KIND RULES`: how a page asks for something
br_wish() { printf '{"kind": "%s", "method": "GET", "body": null, "headers": [], "policy": "", "mode": "no-cors", "credentials": "", "redirect": "", "ask_first": false, "upgrade": "", "integrity": "", "sandbox": [], "source": "", "rules": %s}' "$1" "$2"; }
# A page that its server shuts in is of no site. (The real one runs no scripts then.)
br_alone="http://one.test/say/x?h=$(br_quoted $'Content-Type: text/html\nContent-Security-Policy: sandbox allow-scripts\nSet-Cookie: own=1')&b=$(br_quoted '[["fetch", "http://one.test/say/secret?b=secret", {"credentials": "include"}],
    ["fetch", "http://one.test/say/form", {"method": "GET", "body": {"bytes": "GET /other HTTP/1.1"}}], ["fetch", "http://one.test/say/both", {"kind": "script", "mode": "no-cors", "credentials": "include", "body": {"bytes": "x"}}]]')"
curl -s -m 5 "$BR_AT/heard" > /dev/null 2>&1
assert_eq "one that is shut in gets nothing of the site that it comes from, and nothing goes along with a GET" "data http://one.test/say/secret?b=secret: 0 error the server does not say that other sites may read this {} []
data http://one.test/say/form: 0 error nobody asks like that {} []
script http://one.test/say/both: 0 error nobody asks like that {} []
GET one.test/say/x
GET one.test/say/secret Origin=null Referer=http://one.test/say/x" "$(br_lies "$br_alone" | grep '^data\|^script'; curl -s -m 5 "$BR_AT/heard" 2>&1 | tr -d '\r' | sed 's/?[^ ]*//')"
# (each of these takes the ten seconds that a page has)
br_lies --script-limit 100 "$(br_says one.test '[["raw", "00000010000000000000", 1], ["wait", "nothing"]]')" > "$BR_W/silent-1" &
br_pid=$!
br_lies --script-limit 100 "$(br_says one.test "[[\"tell\", \"ask\", 1, \"fetch\", \"http://two.test/x\", $(br_wish picture true)], [\"again\", 1, 30000, \"status\", \"\"]]")" > "$BR_W/silent-2" &
wait $br_pid $!
assert_eq "one that begins to say something and never ends is not waited for" "browser: the page has ended (it does not answer)" "$(head -n 1 "$BR_W/silent-1")"
assert_eq "... nor one that does not say whether its own rules let it go somewhere" "browser: the page has ended (it does not answer)" "$(head -n 1 "$BR_W/silent-2")"
curl -s -m 5 "$BR_AT/heard" > /dev/null 2>&1
br_lies --keys f5 "$(br_says two.test "[[\"tell\", \"go\", \"$(br_says one.test '[["tell", "nonsense"]]')\", $(br_wish page false), 0]]")" > /dev/null
assert_eq "a page that ends itself is loaded again for whoever asked for it, not for the user" "GET two.test/say/x
GET one.test/say/x Referer=http://two.test/
GET one.test/say/x Referer=http://two.test/" "$(curl -s -m 5 "$BR_AT/heard" 2>&1 | tr -d '\r')"
if [ -z "$OMG_WINDOWS" ]; then     # (a page as it should be beside one of these: liar.omg needs pipes for that)
    assert_eq "a page reaches into pages of its own site only, and gets from them what a script could" "$(cat $BR_LIES/near.expected)" "$(br_lies http://one.test/page/lies/near.html)"
    assert_eq "a script that waits for another page goes on when that one ends" "wanted here: [get, 0, one]
one an answer
wanted here: [get, 0, two]
two object
[reached, 3, 1, 0, <16 bytes>]
browser: the page has ended (it says nonsense)
three undefined null 0
SecurityError: Failed to read a named property 'four' from 'Window': Blocked a frame with origin \"http://one.test\" from accessing a cross-origin frame.
TypeError: o.f is not a function
and goes on" "$(br_lies "http://one.test/page/lies/near-left.html#ends" | sed '/^<!DOCTYPE/,$d')"
    assert_eq "... and is stopped as one that does not end when that one does not answer" "wanted here: [get, 0, one]
one an answer
[reached, 2, 1, 0, <14 bytes>]
the frame does not answer
Stopped the scripts of this page: one did not end" "$(br_lies --script-limit 1000 "http://one.test/page/lies/near-left.html#silent" | sed '/^<!DOCTYPE/,$d')"
    assert_eq "... and goes on when that one was stopped while it waited for something here" "slow begins
slow ends
one early
two as usual" "$(br_lies --script-limit 3000 "http://one.test/page/lies/near-left.html#early" | grep '^slow\|^one\|^two\|^browser\|^Stopped')"
    assert_eq "... and its scripts are stopped, not the page, when it says nothing about the objects that both hold" "has 100 object
the frame does not answer
Stopped the scripts of this page: one did not end" "$(br_lies --collect-always --script-limit 1000 "http://one.test/page/lies/near-left.html#holds" | grep '^has\|^the frame\|^browser\|^Stopped\|^still')"
    assert_eq "whatever the other page answers, a script gets something or an error" "answers at random
all of it was tried true true" "$(br_lies http://one.test/page/lies/near-victim.html | grep '^answers\|^all of\|^mistake\|^browser')"
fi
assert_eq "what looks right but is anything at all does no harm" "said all of it said all of it said all of it" \
    "$(echo $(for br_c in 1 2 3; do br_lies "http://one.test/say/x?h=$(br_quoted "Content-Type: text/html")&b=$(br_quoted "[[\"any\", $br_c, 1500]]")" | grep -m 1 "^said all"; done))"

if declare -F br_at_window > /dev/null; then
    printf '#!/bin/sh\nexec "%s" --profile "%s" --proxy 127.0.0.1:%s "$@"\n' "$BR_W/liar" "$BR_W/lying-kept" "$BR_PORT" > "$BR_W/lying"
    chmod +x "$BR_W/lying"
    mkdir -p "$BR_W/post"
    printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s"\n' "$BR_W/mailed" > "$BR_W/post/omg-mail"
    printf '#!/bin/sh\nmy=browser; [ "$1" = lying ] && my=liar; shift\nPATH="%s:$PATH" exec "%s/$my" --profile "%s" --proxy 127.0.0.1:%s "$@"\n' "$BR_W/post" "$BR_W" "$BR_W/mailing-kept" "$BR_PORT" > "$BR_W/mailer"
    chmod +x "$BR_W/post/omg-mail" "$BR_W/mailer"
    assert_eq "links to write a mail go to the program for that, after a click" "MAILTO:late@example.org?subject=Tea%20&body=x

for one click one mail, and nothing before it
MAILTO:late@example.org?subject=Tea%20&body=x
mailto:real@example.org?cc=b@example.org

a link does it, and a script does not" "$(br_at_window mailing mailer)"
    assert_eq "a page that says that the user has done something gets a window only when that is so" "Tried: 1098x731 at 0,0 front

before the user does something the page gets no window and no clipboard
http://two.test/say/popup: 1098x731 at 1,28 front
Clicked: 1098x731 at 0,0
given
and for one click it gets one window
secret
a page does not hear what is pasted into the address bar
a page cannot lead elsewhere when the user goes somewhere
http://one.test/page/lies/steps.html
going back leads to the address that was there before
and an answer that never comes takes nobody away from there, nor one that leads elsewhere
a page that ends itself does not take the place of another one in the history
http://one.test/page/%E2%80%AEmoc.knab
a page cannot write its address so that it looks like another, nor lead somewhere to have that above it
http://one.test/page/%E2%80%AEmoc.knab
a frame that the user has not touched gets no key, no window and no clipboard
given
after a click there it does
when the user has clicked elsewhere it cannot take the keys back
Finished: 1098x731 at 0,0 front
http://two.test/say/popup: 1098x731 at 1,28
Clicked: 1098x731 at 0,0
it got the click once, although the page around has passed it on three times" "$(br_at_window lying lying)"
fi
