# Bookmarks. Part of tests/browser.sh, after memory.sh and saving.sh: the
# browser is built, and the server plays every site at $BR_PORT.

BR_MARKS="$BR_W/marks"
br_marks() { "$BR_W/browser" --dump --wait 200 --profile "$BR_MARKS" --downloads "$BR_W/marks-out" "$@" 2>&1 | tr -d '\r'; }
# the titles and the addresses on the page that shows them
br_marked() { br_marks "$@" about:bookmarks | grep -o '<p class="v"><a href="[^"]*">[^<]*' | sed 's/.*href="//; s/">/ /'; }

# pages/bookmarks.html is what other browsers write: tags that nobody closes,
# folders, their own schemes
br_marks "about:bookmark-import?file=tests/browser/pages/bookmarks.html" >/dev/null
br_all='http://example.org/ Another
http://nameless.test/x http://nameless.test/x
https://www.example.com/?a=1&amp;b=2 zwei &lt;b&gt; Überall'
assert_eq "bookmarks of another browser are taken over, but only of pages" "$br_all" "$(br_marked)"
br_marks about:bookmark-import >/dev/null
br_marks "about:bookmark-import?file=$(br_quoted "$BR_W/not-there")" >/dev/null
br_marks about:bookmark-export >/dev/null
assert_eq "... and can be given to one" '    <DT><A HREF="http://example.org/">Another</A>
    <DT><A HREF="http://nameless.test/x">http://nameless.test/x</A>
    <DT><A HREF="https://www.example.com/?a=1&amp;b=2">zwei &lt;b> Überall</A>' \
    "$(sed -n 's/ ADD_DATE="[0-9]*"//; /<DT>/p' "$BR_W/marks-out/bookmarks.html")"
mv "$BR_MARKS" "$BR_W/marks-before"
br_marks "about:bookmark-import?file=$(br_quoted "$BR_W/marks-out/bookmarks.html")" >/dev/null
assert_eq "... which finds the same" "$br_all" "$(br_marked)"
assert_eq "a private window does not have them" "" "$(br_marked --private)"
br_marks --proxy 127.0.0.1:$BR_PORT --wait 1000 "$(br_site one.test "" "location.href = 'about:bookmark-remove?$(br_quoted "$(br_quoted http://example.org/)")'")" >/dev/null
assert_eq "a page cannot remove one" "$br_all" "$(br_marked)"
br_marks "about:bookmark-remove?$(br_quoted http://example.org/)" >/dev/null
br_marks about:forget-everything >/dev/null
assert_eq "the user can, and \"Forget everything\" leaves the others alone" "$(printf '%s' "$br_all" | sed 1d)" "$(br_marked)"

if [ "$(omg_default_target)" = linux-x64 ]; then
    assert_eq "a star and keys make them, and the address field offers them" "those of another browser are taken over
the star
Ctrl+D
removed again
offered after everything else is forgotten
not in a private window" "$(br_at_window bookmarks start)"
    assert_eq "... and they are in the user's own folder" "1 1 0" \
        "$(cat "$BR_W/user-bookmarks/home/.local/share/omg/browser"/bookmarks.* | grep -c '"First page"') $(cat "$BR_W/user-bookmarks/home/.local/share/omg/browser"/bookmarks.* | grep -c '"Another"') $(cat "$BR_W/user-bookmarks/home/.local/share/omg/browser"/bookmarks.* | grep -c Alone)"
fi
