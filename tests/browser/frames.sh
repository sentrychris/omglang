# Pages in frames: each is a process of its own (tools/browser/family.omg). Part of tests/browser.sh: the server
# plays every site at $BR_PORT.

"$BR_W/browser" tests/browser/shown/framed.html --page-only --size 800x309 --screenshot "$BR_W/framed.png" >/dev/null 2>&1
assert_eq "frames look as in Chromium: cut off, covered, see-through, larger and smaller" "21 parts, 0 differ" \
    "$(br alike "$BR_W/framed.png" tests/browser/shown/framed.png 133 103 1.5)"

# `br_frames PAGE [OPTION]`. What several pages write has no order but for each of them. A line begins with the name of its page.
br_frames() {
    br_page ${2:-} --page-only --size 800x600 --proxy "http://127.0.0.1:$BR_PORT" "http://one.test/page/$1.html" | grep -v '^Failed to execute .postMessage' > "$BR_W/$1.txt"
    grep -v '^\(one\|two\|top\|in\): ' "$BR_W/$1.txt"
    for br_name in one two in; do grep "^$br_name: " "$BR_W/$1.txt"; done
}
# (where a line is not as in Chromium the file in want/ says so)
while IFS='|' read -r br_name br_what; do
    assert_eq "$br_what" "$(tr -d '\r' < "tests/browser/want/js-$br_name.txt" | grep -v '^#')" "$(br_frames "$br_name")"
done <<'EOF'
frames-talk|scripts of pages in frames find one another and talk, as in Chromium, and see nothing else of one another
frames-load|frames load when they should, and say so
frames-lead|links, forms and scripts lead frames and the page around them
frames-rules|what the rules of a page, of its frames and of servers allow in frames
frames-draw|pictures, their pixels and matrices go to a page of another site and back, as in Chromium
frames-near|scripts do with what is in a frame of their own site what they like, as in Chromium: read, write, call, make, inherit from it
frames-near-more|... in both directions and through three pages, with prototypes, proxies, symbols, generators and errors
frames-near-move|... nodes go from one page to the other and stay the same objects; events and observers find them there
frames-near-borrow|... built-in functions of one page take objects of the other: nodes, ranges, forms, canvases, buffers
frames-near-focus|... the focus goes from one page to the other at once, and both hear of it
frames-near-focused|... with the events of the elements in Chromium's order
frames-near-keep|... what may not stand in the other page stays where it was, what moves keeps all that was done to it, pictures of other sites cannot be read, and who watches can stop when the frame has gone
frames-near-loads|... what is done with a page that still loads is there when it has loaded
frames-near-empty|empty frames are there at once, and scripts write into them; "javascript:" addresses; frames whose own scripts are off
frames-near-race|four pages that reach into one another at the same time see no script half done, and end while others wait for them
EOF
for br_again in frames-talk frames-near-more frames-near-move frames-near-race; do
    br_before=$(sort "$BR_W/$br_again.txt")
    assert_eq "... and the same while memory is collected at every chance ($br_again)" "$br_before" "$(br_frames $br_again --collect-always > /dev/null; sort "$BR_W/$br_again.txt")"
done

assert_eq "a page from the disk keeps its frames when the user goes back and forward in it" "1  mine
2 #part1 mine
3 #part2 mine
4 #part1 mine
5  mine
6 #part1 mine
7 #pushed mine" "$(br_page tests/browser/pages/js/frames-near-steps.html)"
br_page --collect-always --verbose tests/browser/pages/js/frames-come.html > "$BR_W/frames-come.txt"
assert_eq "frames come and go before the page is loaded, and what is left of them is freed" "40 rounds, all closed, loaded meanwhile
the same number of objects" "$(grep '^40 rounds' "$BR_W/frames-come.txt"
    sed -n 's/^collected in .* \([0-9]*\) left$/\1/p' "$BR_W/frames-come.txt" | awk 'NR == 10 { first = $1 } { last = $1 } END {
        print (NR > 30 && last < first + 30 ? "the same number of objects" : first " objects, then " last " after " NR) }')"

br_page --collect-always --verbose --proxy "http://127.0.0.1:$BR_PORT" http://one.test/page/frames-near-hold.html > "$BR_W/frames-hold.txt"
assert_eq "objects of several pages that hold one another are freed when no script reaches them, and only then" "40 rounds 1 2 mine b true
400 circles, none is left" "$(grep '^40 rounds' "$BR_W/frames-hold.txt"
    sed -n 's/^collected in .* \([0-9]*\) left$/\1/p' "$BR_W/frames-hold.txt" | awk 'NR == 1 { first = $1 } { last[NR % 6] = $1 } END {
        for (i in last) if (last[i] > most) most = last[i]
        print (NR > 40 && most < first + 300 ? "400 circles, none is left" : first " objects, then " most " after " NR) }')"

# `br_file_in ATTRIBUTES HOST PAGE`: what is saved when a frame with these leads there
br_file_in() {
    rm -rf "$BR_W/from-frames"
    "$BR_W/browser" --dump --wait 1500 --downloads "$BR_W/from-frames" --proxy "http://127.0.0.1:$BR_PORT" \
        "http://one.test/say/x?h=$(br_quoted "Content-Type: text/html")&b=$(br_quoted "<iframe $1 src=\"http://$2/say/$3\"></iframe>")" >/dev/null 2>&1
    ls "$BR_W/from-frames" 2>/dev/null | tr '\n' ' '
}
br_thing="thing.bin?h=$(br_quoted "Content-Type: application/x-thing")&b=x"
br_leads="y?h=$(br_quoted "Content-Type: text/html")&b=$(br_quoted "<script>location = 'http://two.test/say/thing.bin?h=Content-Type:application/x-thing&b=x'</script>")"
assert_eq "a page saves a file through a frame, but not where the frame is shut in, nor does a page of another site there by itself" \
    "thing.bin , , thing.bin , " \
    "$(br_file_in "" two.test "$br_thing"), $(br_file_in "sandbox=allow-scripts" two.test "$br_thing"), $(br_file_in "" one.test "$br_leads"), $(br_file_in "" two.test "$br_leads")"

if declare -F br_at_window > /dev/null; then
    assert_eq "the mouse and the keys go to the page in the frame, as in Chromium" "$(sed -n 's/^echo //p' tests/browser/frames.script)" "$(br_at_window frames start)"
fi
