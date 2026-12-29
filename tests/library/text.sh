# std/text beside other programs: `patch` has to make the new text of the old one with what
# text.unified gives, and a shell has to see the words that text.command_line was given.

cat > "$TMPDIR_TEST/patches.omg" <<'EOF'
;;;omg
import "std/text" as text
import "std/files" as files
import "std/random" as random
alloc dice := random.Source(8)
for i in 0..60 {
    alloc old := [f"{dice.between(0, 9)}\n" for _ in 0..dice.between(0, 40)]
    alloc new := [dice.chance(0.1) ? "new\n" : x for x in old if not dice.chance(0.05)]
    if dice.chance(0.3) { append(new, "without an end") }
    if dice.chance(0.3) { append(old, "the old end") }
    old := list_join(old, "")
    new := list_join(new, "")
    if old == new { continue }
    files.save(f"{args[1]}/{i}.old", old)
    files.save(f"{args[1]}/{i}.new", new)
    files.save(f"{args[1]}/{i}.patch", text.unified(old, new, {old: "text", new: "text", around: dice.between(0, 4)}))
}
EOF
if command -v patch >/dev/null 2>&1; then
    mkdir -p "$TMPDIR_TEST/patches"
    "$OMG_NATIVE" "$TMPDIR_TEST/patches.omg" "$TMPDIR_TEST/patches"
    library_wrong=""
    library_count=0
    for library_patch in "$TMPDIR_TEST"/patches/*.patch; do
        library_name="${library_patch%.patch}"
        library_count=$((library_count + 1))
        # (An option of its own keeps the ends of lines on Windows as they are.)
        patch --binary -s -o "$library_name.got" "$library_name.old" "$library_patch" >/dev/null 2>&1
        cmp -s "$library_name.got" "$library_name.new" || library_wrong="$library_wrong $(basename "$library_name")"
    done
    assert_eq "std/text: patch reads what changed" "" "$library_wrong"
    [ "$library_count" -gt 40 ] || fail "std/text: only $library_count patches were tried"
fi

cat > "$TMPDIR_TEST/words.omg" <<'EOF'
;;;omg
import "std/text" as text
emit "printf '<%s>' " + text.command_line(["a b", "it's", "$HOME", "*", "", "\\", "\"", "~", "a\nb", "é", "-n", "`x`", "a=b", "#"])
EOF
assert_eq "std/text: a shell reads a command line" "<a b><it's><\$HOME><*><><\\><\"><~><a
b><é><-n><\`x\`><a=b><#>" "$(sh -c "$("$OMG_NATIVE" "$TMPDIR_TEST/words.omg" | tr -d '\r')")"
