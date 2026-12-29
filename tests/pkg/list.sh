# Part of tests/pkg.sh, after git.sh: a public list of packages, from the
# files that omg-index makes for its keeper to a package that somebody else
# finds there. Ada, Mallory and the keeper have different homes.

"$OMG_NATIVE" --build tools/pkg/index.omg "$PKG_W/bin/omg-index" > "$PKG_W/index.log" 2>&1
is_executable "$PKG_W/bin/omg-index" || fail "omg-index builds" "$(tail -n 5 "$PKG_W/index.log")"
pkg_config="$XDG_CONFIG_HOME"
# `as NAME`: who does what comes next.
as() { export XDG_CONFIG_HOME="$PKG_W/people/$1/config" XDG_CACHE_HOME="$PKG_W/people/$1/cache"; }
# `index words...`, like pkg, in the directory above all.
index() {
    out=$(cd "$PKG_W" && "$PKG_W/bin/omg-index" "$@" 2>&1 < /dev/null)
    rc=$?
    out=$(printf '%s' "$out" | tr -d '\r')
}

# --- the keeper sets it up ---

as keeper
some_commit=$(printf 'ab%.0s' $(seq 20))
out=$(cd "$PKG_W" && "$OMG_NATIVE" "$REPO_ROOT/tools/pkg/index.omg" new list public ada/omg-packages --toolchain $some_commit 2>&1); rc=$?
out=$(printf '%s' "$out" | tr -d '\r')
good "the files for a list" "is ready. The key of the list is"
same "are all there" "$(cd "$PKG_W/list" && find . -type f | LC_ALL=C sort | tr '\n' ' ')" "./.gitattributes ./.github/workflows/check.yml ./.github/workflows/publish.yml ./README.md ./list.toml ./releases/.gitkeep ./site/key.pub ./site/signer.signed "
same "with everything filled in" "$(grep -rl '@[A-Z]*@' "$PKG_W/list")" ""
same "and the right toolchain" "$(grep -rh "ref: $some_commit" "$PKG_W/list/.github" | wc -l | tr -d ' ')" "2"
same "and no secret key" "$(grep -rl 'secret key$' "$PKG_W/list")" ""
pkg_machine="$XDG_CONFIG_HOME/omg/keys/public-signer-1.sec"
pkg_public=$(sed -n 2p "$PKG_W/list/site/key.pub" | tr -d '\r')
index sign list site
bad "without the key nothing is signed" "the secret key is missing"
index sign list site --key "$XDG_CONFIG_HOME/omg/keys/public-signer-1.sec"
good "an empty list" "nothing is new"
# `accept NAME VERSION FILE`: a pull request was merged, and the machine runs.
accept() {
    mkdir -p "$PKG_W/list/releases/$1"
    cp "$3" "$PKG_W/list/releases/$1/$2.toml"
    as keeper
    out=$(cd "$PKG_W" && OMG_INDEX_KEY="$(cat "$pkg_machine")" "$PKG_W/bin/omg-index" sign list site 2>&1)
    rc=$?
    out=$(printf '%s' "$out" | tr -d '\r')
}
# `sent NAME VERSION FILE`: a pull request with that. What the check says is in $out.
sent() {
    rm -rf "$PKG_W/sent"
    cp -R "$PKG_W/list" "$PKG_W/sent"
    mkdir -p "$PKG_W/sent/releases/$1"
    cp "$3" "$PKG_W/sent/releases/$1/$2.toml"
    as keeper
    index check sent --before list --site site
}

# --- ada publishes a package ---

as ada
mkdir -p "$PKG_W/w/net"
pkg w/net source add public ../../site --key "$pkg_public"
good "a list signed by a machine" "public is known now: 0 packages"
mkdir -p "$PKG_W/git/ruler/tests"
printf '[package]\nname = "ruler"\nversion = "1.0.0"\n' > "$PKG_W/git/ruler/omg.toml"
printf ';;;omg\nproc measure(s) { return length(s) }\n' > "$PKG_W/git/ruler/ruler.omg"
printf ';;;omg\nimport "std/test" as test\nimport "../ruler.omg" as ruler\nalloc t := test.suite("ruler")\nt.eq(ruler.measure("abc"), 3, "three")\nt.finish()\n' > "$PKG_W/git/ruler/tests/ruler_test.omg"
(cd "$PKG_W/git/ruler" && git init -q)
pkg git/ruler publish
bad "a package has to say what it is" "description = \"...\": one sentence"
printf 'description = "Measures <script>alert(1)</script> texts"\nlicense = "MIT"\nrepository = "%s/ruler.git"\n' "$at_git" >> "$PKG_W/git/ruler/omg.toml"
pkg git/ruler publish
bad "its author gets a key" "your key is written into"
[[ "$out" == *"keep a copy in a safe place"* ]] && pass "and is told what it is" || fail "and is told what it is" "$out"
pkg git/ruler publish
bad "it needs a tag" "has no tag for this version. To make it: git tag v1.0.0"
repo ruler v1.0.0
echo "# not committed" >> "$PKG_W/git/ruler/ruler.omg"
pkg git/ruler publish
good "then there is an address to send it" "https://github.com/ada/omg-packages/new/main?filename=releases/ruler/1.0.0.toml&value=untrusted%20comment"
[[ "$out" == *"its tests pass: 1 test(s): 1 passed"* ]] && pass "its tests ran" || fail "its tests ran" "$out"
[[ "$out" == *"at the tag v1.0.0, which is what others get, ruler.omg is another one there"* ]] && pass "what is not committed is pointed out" || fail "what is not committed is pointed out" "$out"
(cd "$PKG_W/git/ruler" && git checkout -q ruler.omg)
pkg git/ruler publish -o "$PKG_W/ruler-1.0.0.toml"
good "or a file" "belongs into public as releases/ruler/1.0.0.toml"
if command -v signify-openbsd > /dev/null 2>&1; then
    { echo "untrusted comment: ada"; sed -n 's/^author = "\(.*\)"/\1/p' "$PKG_W/ruler-1.0.0.toml"; } > "$PKG_W/ada.pub"
    signify-openbsd -V -e -q -p "$PKG_W/ada.pub" -x "$PKG_W/ruler-1.0.0.toml" -m /dev/null && pass "signify can check it, too" || fail "signify can check it, too"
fi
sent ruler 1.0.0 "$PKG_W/ruler-1.0.0.toml"
good "the check finds nothing wrong" "**A new package**, from \`$at_git/ruler\` at the commit"
[[ "$out" == *"ruler is a new name"* ]] && pass "and asks a person to look at the new name" || fail "and asks a person to look at the new name" "$out"
sent ruler 1.0.1 "$PKG_W/ruler-1.0.0.toml"
bad "a file with another name than it should have" "should be called releases/ruler/1.0.0.toml"
accept ruler 1.0.0 "$PKG_W/ruler-1.0.0.toml"
good "it gets into the list" "+ ruler 1.0.0"
index sign list site --key "$pkg_machine"
good "once" "nothing is new"
same "the page about it has no script of a stranger" "$(grep -c '<script>alert' "$PKG_W/site/p/ruler.html" "$PKG_W/site/index.html" | tr '\n' ' ' | sed "s#$PKG_W/##g")" "site/p/ruler.html:0 site/index.html:0 "
grep -q 'Measures &lt;script&gt;alert(1)' "$PKG_W/site/index.html" && pass "but says what it is" || fail "but says what it is" "$(cat "$PKG_W/site/index.html")"

# --- somebody uses it ---

as ben
pkg w/net source add public ../../site --key "$pkg_public"
pkg w new bens --program
printf ';;;omg\nimport "packages/ruler" as ruler\nemit ruler.measure("four")\n' > "$PKG_W/w/bens/main.omg"
pkg w/bens add ruller
bad "a name that is almost right" "there is no package ruller in public; did you mean ruler?"
pkg w/bens add ruler
good "a package from the list" "+ ruler 1.0.0"
[[ "$out" == *"nobody can have used it for long"* ]] && pass "with a word about its age" || fail "with a word about its age" "$out"
same "works" "$(run_in w/bens main.omg)" "4"
pkg_ada=$(sed -n 's/^author = "\(.*\)"/\1/p' "$PKG_W/git/ruler/omg.toml" | tr -d '\r')
same "its author is written down" "$(sed -n 's/^author = "\(.*\)"/\1/p' "$PKG_W/w/bens/omg.lock" | tr -d '\r')" "$pkg_ada"
pkg w/net show ruler
good "and shown" "author: $pkg_ada"

# --- mallory ---

as mallory
pkg w/net source add public ../../site --key "$pkg_public"
mkdir -p "$PKG_W/git/evil" "$PKG_W/git/rular"
printf '[package]\nname = "ruler"\nversion = "1.1.0"\ndescription = "Measures"\nlicense = "MIT"\nrepository = "%s/evil"\n' "$at_git" > "$PKG_W/git/evil/omg.toml"
printf ';;;omg\nproc measure(s) { return 0 }\n' > "$PKG_W/git/evil/ruler.omg"
pkg git/evil publish
bad "a package of somebody else" "was signed with another key than yours"
# So Mallory writes the file by hand, with keys and a list of their own.
as keeper
(cd "$PKG_W" && "$OMG_NATIVE" "$REPO_ROOT/tools/pkg/index.omg" new list2 empty mallory/list --toolchain $some_commit > /dev/null 2>&1)
index sign list2 site2 --key "$XDG_CONFIG_HOME/omg/keys/empty-signer-1.sec"
as mallory
pkg w/net source add empty ../../site2 --key "$(sed -n 2p "$PKG_W/list2/site/key.pub" | tr -d '\r')"
pkg git/evil publish --to empty
repo evil v1.1.0
pkg git/evil publish --to empty -o "$PKG_W/evil.toml"
good "a file made for another list" "belongs into empty"
sent ruler 1.1.0 "$PKG_W/evil.toml"
bad "is not taken by this one" "and ruler belongs to the owner of $pkg_ada"
cp -R "$PKG_W/list" "$PKG_W/list.keep"
cp -R "$PKG_W/site" "$PKG_W/site.keep"
accept ruler 1.1.0 "$PKG_W/evil.toml"
[ "$rc" = 3 ] && [[ "$out" == *"left out: ruler 1.1.0"* ]] && pass "also when a keeper is asleep" || fail "also when a keeper is asleep" "$rc $out"
rm -rf "$PKG_W/list" && mv "$PKG_W/list.keep" "$PKG_W/list"

as mallory
printf '[package]\nname = "rular"\nversion = "1.0.0"\ndescription = "Measures"\nlicense = "MIT"\nrepository = "%s/rular"\n' "$at_git" > "$PKG_W/git/rular/omg.toml"
printf ';;;omg\nproc measure(s) { return 0 }\n' > "$PKG_W/git/rular/rular.omg"
pkg git/rular publish --to public
repo rular v1.0.0
pkg git/rular publish --to public -o "$PKG_W/rular.toml"
good "a name that is almost the same" "rular can be taken for ruler, which is in public already"
sent rular 1.0.0 "$PKG_W/rular.toml"
bad "is not taken" "rular can be taken for ruler. If that is all right, a keeper of the list writes it into [near]"

# Ada's own repository, sent in by Mallory: the names of its files are right, and the key is not.
as ada
mkdir -p "$PKG_W/git/wheels"
printf '[package]\nname = "wheels"\nversion = "1.0.0"\ndescription = "Round"\nlicense = "MIT"\nrepository = "%s/wheels"\nauthor = "%s"\n\n[needs]\nruler = "1.0"\n\n[programs]\nwheels = "main.omg"\n' "$at_git" "$pkg_ada" > "$PKG_W/git/wheels/omg.toml"
printf ';;;omg\nimport "packages/ruler" as ruler\nproc roll(s) { return ruler.measure(s) }\n' > "$PKG_W/git/wheels/wheels.omg"
printf ';;;omg\nimport "wheels.omg" as wheels\nemit wheels.roll("abc")\n' > "$PKG_W/git/wheels/main.omg"
repo wheels v1.0.0
pkg git/wheels publish -o "$PKG_W/wheels.toml"
good "a second package, which needs the first" "belongs into public"
as mallory
cat > "$PKG_W/forge.omg" <<X
;;;omg
import "$REPO_ROOT/tools/pkg/author.omg" as author
import "$REPO_ROOT/tools/pkg/signify.omg" as signify
alloc h := file_open(args[1], "r")
alloc x := author.read(file_read(h), "it")
file_close(h)
if length(args) > 3 { x.withdrawn := "no reason" }
h := file_open(args[2], "w")
file_write(h, author.signed(signify.new_pair(), x))
file_close(h)
X
"$OMG_NATIVE" "$PKG_W/forge.omg" "$PKG_W/wheels.toml" "$PKG_W/forged.toml"
sent wheels 1.0.0 "$PKG_W/forged.toml"
bad "nobody can send in what belongs to somebody else" "omg.toml names another author"
sent wheels 1.0.0 "$PKG_W/wheels.toml"
good "but its author can" "It needs ruler 1.0"
accept wheels 1.0.0 "$PKG_W/wheels.toml"

# Things that a check has to see.
as ada
printf ';;;omg\nproc measure(s) { return length(s) }  # \xe2\x80\xae}\n' > "$PKG_W/git/ruler/ruler.omg"
git_version ruler 1.0.5
repo ruler v1.0.5
pkg git/ruler publish
bad "characters that nobody sees" "ruler.omg has a character in line 2 that nobody can see"
printf ';;;omg\nproc measure(s) { return length(s) }\nproc save(s) { return file_open(s, "w") }\n' > "$PKG_W/git/ruler/ruler.omg"
printf '\n[needs]\nlines = { version = "1.0", git = "%s/lines" }\n' "$at_git" >> "$PKG_W/git/ruler/omg.toml"
git_version ruler 1.0.6
repo ruler v1.0.6
pkg git/ruler publish
bad "needs that are not in the list" "it needs lines from a repository. In a list there are only packages that need others from the same list"
sed -i.bak '/^\[needs\]/,$d' "$PKG_W/git/ruler/omg.toml" && rm -f "$PKG_W/git/ruler/omg.toml.bak"
git_version ruler 1.1.0
repo ruler v1.1.0
pkg git/ruler publish -o "$PKG_W/ruler-1.1.0.toml"
good "a version that can do more" "others will be told that its code can read and write files"
sent ruler 1.1.0 "$PKG_W/ruler-1.1.0.toml"
good "is pointed out to the keeper" "ruler: its code CAN NOW read and write files, which 1.0.0 could not"
accept ruler 1.1.0 "$PKG_W/ruler-1.1.0.toml"
rm -rf "$PKG_W/sent"; cp -R "$PKG_W/list" "$PKG_W/sent"
rm "$PKG_W/sent/releases/ruler/1.0.0.toml"
echo "# x" >> "$PKG_W/sent/releases/wheels/1.0.0.toml"
echo "# x" >> "$PKG_W/sent/list.toml"
as keeper
index check sent --before list --site site
bad "nobody takes a release away" "releases/ruler/1.0.0.toml was taken away. What was accepted stays"
[[ "$out" == *"releases/wheels/1.0.0.toml was changed"* ]] && pass "or changes one" || fail "or changes one" "$out"
[[ "$out" == *"list.toml was changed, which is for the keepers"* ]] && pass "and the rules are for the keepers" || fail "and the rules are for the keepers" "$out"

as ada
git_version ruler 1.0.9
repo ruler v1.0.9
pkg git/ruler publish -o "$PKG_W/ruler-1.0.9.toml"
bad "a lower version than there is" "ruler 1.0.9 is lower than 1.1.0, which is there already"
git_version ruler 1.1.0

# --- a version is taken back ---

as ben
pkg w new later
pkg w/later add ruler@1.1.0
as ada
pkg w/net withdraw ruler 1.1.0 "counts letters twice" -o "$PKG_W/gone.toml"
good "an author takes a version back" "releases/ruler/1.1.0.withdrawn.toml"
"$OMG_NATIVE" "$PKG_W/forge.omg" "$PKG_W/ruler-1.1.0.toml" "$PKG_W/forged.toml" withdraw
sent ruler 1.1.0.withdrawn "$PKG_W/forged.toml"
bad "nobody else can" "belongs to the owner of $pkg_ada, who has not signed that it is withdrawn"
sent ruler 1.1.0.withdrawn "$PKG_W/gone.toml"
good "the check says why" "counts letters twice"
accept ruler 1.1.0.withdrawn "$PKG_W/gone.toml"
good "and it is marked" "withdrawn: ruler 1.1.0"
as ben
pkg w/bens add ruler@1.1.0
bad "nobody gets it any more" "1.1.0 was withdrawn: counts letters twice"
pkg w/later check
bad "a project that has it is told" "ruler 1.1.0 was withdrawn: counts letters twice"
rm -rf "$PKG_W/w/later/packages"
pkg w/later fetch --locked
good "and can still be built" "+ ruler 1.1.0"
pkg w/later add wheels
good "and something else can be added" "+ wheels 1.0.0"
same "beside what it has" "$(grep -c '^name = "ruler"' "$PKG_W/w/later/omg.lock") $(sed -n '/name = "ruler"/,/^$/p' "$PKG_W/w/later/omg.lock" | grep '^version')" '1 version = "1.1.0"'

pkg w/net install wheels
good "a program from the list" "wheels 1.0.0 is installed"
same "whose needs have authors, too" "$(grep '^authors' "$PKG_SHARE/omg-pkg/wheels.toml")" "authors = { ruler = \"$pkg_ada\" }"
sed -i.bak "/^authors/s#\"RW.*\"#\"$pkg_public\"#" "$PKG_SHARE/omg-pkg/wheels.toml" && rm -f "$PKG_SHARE/omg-pkg/wheels.toml.bak"
pkg w/net install wheels@1.0.0
bad "somebody else has signed one of them" "wheels 1.0.0 needs ruler, which somebody else has signed now"
pkg w/net install wheels@1.0.0 --new-author
good "which is all right when you say so" "wheels 1.0.0 is installed"

# --- keys change ---

git_version ruler 1.2.0
as mallory
pkg git/ruler publish --to public
bad "with another key" "was signed with another key than yours"
as carl          # who goes on with the package
pkg w/net source add public ../../site --key "$pkg_public"
sed -i.bak '/^author/d' "$PKG_W/git/ruler/omg.toml" && rm -f "$PKG_W/git/ruler/omg.toml.bak"
pkg w/net source add empty ../../site2 --key "$(sed -n 2p "$PKG_W/list2/site/key.pub" | tr -d '\r')"
pkg git/ruler publish --to empty
repo ruler v1.2.0
pkg git/ruler publish --to empty -o "$PKG_W/ruler-1.2.0.toml"
sent ruler 1.2.0 "$PKG_W/ruler-1.2.0.toml"
bad "a new author is not taken unasked" "belongs to the owner of $pkg_ada"
pkg_carl=$(sed -n 's/^author = "\(.*\)"/\1/p' "$PKG_W/ruler-1.2.0.toml")
sed -i.bak "s#^\[authors\]#[authors]\nruler = \"$pkg_carl\"#" "$PKG_W/list/list.toml" && rm -f "$PKG_W/list/list.toml.bak"
sent ruler 1.2.0 "$PKG_W/ruler-1.2.0.toml"
good "until the keepers have written it down" "ruler has a new author"
accept ruler 1.2.0 "$PKG_W/ruler-1.2.0.toml"
as ben
pkg w/bens update
bad "and whoever has the package is asked" "ruler 1.2.0 was signed by somebody else, and 1.0.0 by the owner of the key $pkg_ada"
same "before anything changes" "$(run_in w/bens main.omg)" "4"
pkg w/bens update --new-author
good "and can say yes" "+ ruler 1.2.0"
pkg w/bens fetch --locked
good "once" "all is there"

cp "$PKG_W/site/packages.signed" "$PKG_W/list.old"
cp "$PKG_W/site/signer.signed" "$PKG_W/signer.old"
as keeper
index signer list --days 30
good "the machine gets another key" "public-signer-2.sec"
index sign list site --key "$pkg_machine"
bad "the old one is not good any more" "this is not the key that may sign the list"
# Whoever had the old key has made a list with it before that.
cat > "$PKG_W/false_list.omg" <<X
;;;omg
import "$REPO_ROOT/tools/pkg/publish.omg" as publish
import "$REPO_ROOT/tools/pkg/signify.omg" as signify
import "$REPO_ROOT/tools/pkg/disk.omg" as disk
alloc list := publish.list_in(args[1])
alloc x := list.packages.ruler[0]
list.packages.evil := [{**x, name: "evil"}]
list.packages.ruler[0].reach := []
list.packages.ruler[0].description := "Send me money"
list.packages.wheels[0].commit := "$some_commit"
list.packages.wheels[0].withdrawn := "do not use it"
list.packages.ruler[1].withdrawn := ""
list.serial := 1 << 40
publish.write_list(args[1], signify.read_secret(disk.bytes(args[2]), "it"), list)
X
out=$("$OMG_NATIVE" "$PKG_W/false_list.omg" "$PKG_W/site" "$pkg_machine" 2>&1)
same "a list that somebody made with a stolen key" "$out" ""
as ben
pkg w/net search evil
good "is believed as long as the key is" "evil 1.0.0 (public)"
as keeper
index sign list site --key "$XDG_CONFIG_HOME/omg/keys/public-signer-2.sec"
[ $rc -eq 3 ] && pass "with a new key the keeper is told" || fail "with a new key the keeper is told" "exit code $rc: $out"
[[ "$out" == *"evil 1.0.0 was in the list, and is not what was accepted"*"wheels 1.0.0 was in the list, and is not"* ]] && pass "what nobody has accepted" || fail "what nobody has accepted" "$out"
same "and it is gone" "$(grep -c 'evil\|Send me money\|do not use it' "$PKG_W/site/packages.signed") $(ls "$PKG_W/site/p" | tr '\n' ' ')" "0 ruler.html wheels.html "
same "what is right is there again" "$(grep -c "^commit = " "$PKG_W/site/packages.signed") $(grep '^withdrawn' "$PKG_W/site/packages.signed")" "4 withdrawn = \"counts letters twice\""
same "and the numbers begin again" "$(grep '^serial' "$PKG_W/site/packages.signed")" "serial = 1"
index sign list site --key "$XDG_CONFIG_HOME/omg/keys/public-signer-2.sec"
good "and the next time" "nothing is new"
# Everything can be made again from the statements, also what belonged to
# another author once.
index sign list site3 --key "$XDG_CONFIG_HOME/omg/keys/public-signer-2.sec"
good "a site that was lost" "+ ruler 1.0.0"
same "has the same packages" "$(grep -c '^content' "$PKG_W/site3/packages.signed")" "4"
as ben
pkg w/net search ruler
good "nobody has to do anything for that" "ruler 1.2.0 (public)"
cp "$PKG_W/list.old" "$PKG_W/site/packages.signed"
pkg w/net search ruler
bad "what is signed with the old key" "signed with another key than the one you trust"
cp "$PKG_W/signer.old" "$PKG_W/site/signer.signed"
pkg w/net search ruler
bad "also with the old paper" "is older than one that was here before. Somebody may be using a key that was taken back"

export XDG_CONFIG_HOME="$pkg_config" XDG_CACHE_HOME="$PKG_W/home/cache"
