# std/html against others: all trees of tests/browser/trees, which Chromium made, and
# python3 for the names of characters. Sourced by tests/library.sh.

html_data="$REPO_ROOT/tests/library/html"

# Chromium differs from the standard in one tree of each file.
for html_file in "html5lib 1692" "random 1000"; do
    set -- $html_file
    html_said=$("$OMG_NATIVE" "$REPO_ROOT/tests/library/html_test.omg" "$html_data" "$REPO_ROOT/tests/browser/trees/$1.txt" 2>&1 | tail -n 1 | tr -d '\r')
    if [ "$html_said" = "$2 trees, 1 other than in Chromium" ]; then
        pass "std/html, trees of $1.txt"
    else
        fail "std/html, trees of $1.txt" "$html_said"
    fi
done

if command -v python3 >/dev/null 2>&1; then
    cat > "$TMPDIR_TEST/names.py" <<'PY'
import html, html.entities, json, random, sys
r = random.Random(7)
texts = ["a&" + name + after + "b" for name in html.entities.html5 for after in ("", " ", "=", "1", ";")]
pieces = ["&", "amp", "#", "x", ";", "lt", "not", "notin", "1", "41", "A", "&#", "&#x", "g", " ", "é", "copy", "=", "<", '"', "'", ">"]
texts += ["".join(r.choice(pieces) for _ in range(r.randint(1, 9))) for _ in range(20000)]
# (Python leaves out what is no character for people; a browser does not.)
texts = [t for t in texts if "\ufffd" not in html.unescape(t) and all(c >= " " for c in html.unescape(t))]
texts = [t for t in texts if not any(f"&#{x}{n}" in t for x in ("x", "") for n in range(1, 9))]
json.dump([[t, html.unescape(t), html.escape(t)] for t in texts], sys.stdout)
PY
    cat > "$TMPDIR_TEST/names.omg" <<'OMG'
import "std/html" as html
import "std/json" as json
alloc wrong := 0
alloc all := json.parse(read_file(args[1]))
for [text, open, closed] in all {
    # Python writes ' as &#x27; and not as &#39;
    if html.unescape(text) != open or html.unescape(html.escape(text)) != text or length(html.escape(text)) > length(closed) {
        wrong += 1
        if wrong < 5 { emit json.stringify([text, open, html.unescape(text), html.escape(text)]) }
    }
}
emit length(all) > 20000 and wrong == 0 ? "good" : f"{length(all)} texts, {wrong} wrong"
OMG
    python3 "$TMPDIR_TEST/names.py" > "$TMPDIR_TEST/names.json"
    html_said=$("$OMG_NATIVE" "$TMPDIR_TEST/names.omg" "$TMPDIR_TEST/names.json" 2>&1 | tr -d '\r')
    if [ "$html_said" = good ]; then pass "std/html, names of characters as in Python"; else fail "std/html, names of characters as in Python" "$html_said"; fi
fi

# Texts that are made to take long. Each is read, asked, cleaned and written in well
# under a second; what takes time by the square of the length would need hours.
cat > "$TMPDIR_TEST/long.omg" <<'OMG'
import "std/html" as html
proc times(s, n) { return list_join(list_repeat(s, n), "") }
for [front, again] in [["", "<div>"], ["", "<b>"], ["<p>x", "<b id=1><i id=2><u><s><b id=3>"], ["<table>", "x</i>"], ["<table>", "<br>"], ["", "<p><i>"], ["", "&"], ["", "<"],
    ["<!--", "-"], ["<a", " a"], ["<script><!--", "<script>"], ["<svg>", "<p><g>"], ["", "<b><p></b>"], ["", "<a><div>"], ["", "<table><td>"], ["", "<template><tr>"], ["", "<select><option>"],
    [times("<b>", 400), "</b>"], ["<p><button>" + times("<span>", 400), "<hr>"], ["", "<ul><li>"], ["", "<form></form>"]] {
    alloc text := front + times(again, 300000 // length(again))
    alloc page := html.parse(text)
    page.find_all("div b ~ i > p:not(:last-child) + *, :nth-child(2n+1) a")
    alloc sizes := [length(page.html()), length(html.clean(text)), length(html.text_of(page))]
    for size in sizes { if size > 10 * length(text) + 1000 { emit f"{front[:20]} {again}: {size} bytes" } }
}
emit "done"
OMG
html_said=$(timeout 120 "$OMG_NATIVE" "$TMPDIR_TEST/long.omg" 2>&1 | tr -d '\r')
if [ "$html_said" = done ]; then pass "std/html, texts that are made to take long"; else fail "std/html, texts that are made to take long" "$html_said"; fi
