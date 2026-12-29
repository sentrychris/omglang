# Part of tests/pkg.sh: packages straight from Git repositories. They are
# made here with git and handed out by gitserver.omg, which asks git for
# what it says; tests/pkg-web.sh does the same with real servers.

GIT_PORT=19752
export GIT_CONFIG_GLOBAL="$PKG_W/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global user.name ada
git config --global user.email ada@example.org
git config --global init.defaultBranch main
git config --global core.autocrlf false
git config --global commit.gpgsign false
mkdir -p "$PKG_W/git"
"$OMG_NATIVE" --build tests/pkg/gitserver.omg "$PKG_W/bin/gitserver" > /dev/null 2>&1
"$PKG_W/bin/gitserver" $GIT_PORT "$PKG_W/git" > "$PKG_W/gitserver.log" 2>&1 &
PKG_GIT=$!
trap 'kill $PKG_SERVER $PKG_GIT 2>/dev/null' EXIT
at_git=http://127.0.0.1:$GIT_PORT
for try in 1 2 3 4 5 6 7 8 9 10; do
    curl -s -o /dev/null "$at_git/" && break
    sleep 0.3
done

# `repo NAME VERSION`: what lies in git/NAME becomes that version.
repo() {
    (cd "$PKG_W/git/$1" && { [ -d .git ] || git init -q; } && git add -A && git commit -q -m "$1 $2" --allow-empty && git tag "$2")
}
git_version() { version_is "git/$1" "$2"; }

mkdir -p "$PKG_W/git/lines" "$PKG_W/git/boxes/parts" "$PKG_W/git/boxes/tests"
printf '[package]\nname = "lines"\nversion = "1.0.0"\n' > "$PKG_W/git/lines/omg.toml"
printf ';;;omg\nproc line(n) { return "-" * n }\n' > "$PKG_W/git/lines/lines.omg"
sed -i.bak 's/"-" \* n/list_join(list_repeat("-", n), "")/' "$PKG_W/git/lines/lines.omg" && rm -f "$PKG_W/git/lines/lines.omg.bak"
repo lines v1.0.0
printf '[package]\nname = "boxes"\nversion = "0.9.0"\ndescription = "Boxes around words"\n\n[needs]\nlines = { version = "1.0", git = "%s/lines" }\n\n[programs]\nboxes = "main.omg"\n' "$at_git" > "$PKG_W/git/boxes/omg.toml"
printf ';;;omg\nimport "parts/round.omg" as round\nproc box(s) { return round.sides(s) }\n' > "$PKG_W/git/boxes/boxes.omg"
printf ';;;omg\nimport "packages/lines" as lines\nproc sides(s) { return lines.line(3) + s + lines.line(3) }\n' > "$PKG_W/git/boxes/parts/round.omg"
printf ';;;omg\nimport "boxes.omg" as boxes\nemit boxes.box(length(args) > 1 ? args[1] : "box")\n' > "$PKG_W/git/boxes/main.omg"
echo "secret plans" > "$PKG_W/git/boxes/.hidden"
repo boxes v0.9.0
git_version boxes 1.0.0
repo boxes 1.0.0
printf ';;;omg\n# better\nimport "parts/round.omg" as round\nproc box(s) { return round.sides(s) }\n' > "$PKG_W/git/boxes/boxes.omg"
git_version boxes 1.1.0
(cd "$PKG_W/git/boxes" && git add -A && git commit -q -m "1.1.0" && git tag -a -m "annotated" v1.1.0)
(cd "$PKG_W/git/boxes" && git tag nightly && git tag v2 && git tag v1.2.0-rc1)

pkg w new user --program
printf ';;;omg\nimport "packages/boxes" as boxes\nemit boxes.box("user")\n' > "$PKG_W/w/user/main.omg"
pkg w/user add $at_git/boxes@1.0
good "a package from a Git repository" "+ boxes 1.0.0"
[[ "$out" == *"+ lines 1.0.0"* ]] && pass "with what it needs from another one" || fail "with what it needs from another one" "$out"
same "it can be imported" "$(run_in w/user main.omg)" "---user---"
same "what is written down" "$(grep '^boxes' "$PKG_W/w/user/omg.toml")" "boxes = { version = \"1.0\", git = \"$at_git/boxes\" }"
git_commit=$(cd "$PKG_W/git/boxes" && git rev-parse '1.0.0^{commit}')
same "with the commit" "$(sed -n '/name = "boxes"/,/^$/p' "$PKG_W/w/user/omg.lock" | grep '^\(git\|commit\|needs\)')" "git = \"$at_git/boxes\"
commit = \"$git_commit\"
needs = { lines = { version = \"1.0.0\", git = \"$at_git/lines\" } }"
same "only what belongs to the package" "$(cd "$PKG_W/w/user/packages/boxes" && find . -type f ! -name .omg-package | LC_ALL=C sort | tr '\n' ' ')" "./boxes.omg ./main.omg ./omg.toml ./parts/round.omg "
# The same files, packed on this computer, have the same content.
(cd "$PKG_W/git" && git clone -q boxes ../w/boxes-1 2>/dev/null && cd ../w/boxes-1 && git checkout -q 1.0.0)
pkg w/boxes-1 pack -o ../boxes.tar.gz
same "whoever packs them gets the same content" "content = \"$(gunzip < "$PKG_W/w/boxes.tar.gz" | openssl dgst -sha256 | sed 's/.*= *//')\"" "$(sed -n '/name = "boxes"/,/^$/p' "$PKG_W/w/user/omg.lock" | grep '^content')"
pkg w/user check
good "nothing is wrong with it" "all is well"
pkg w/user list
same "who needs what, and from where" "$out" "boxes 1.0.0 ($at_git/boxes)
    lines 1.0.0 ($at_git/lines)"
pkg w/user update
good "the newest version, with an annotated tag" "+ boxes 1.1.0"
pkg w/user fetch --offline --locked
good "what is there is there offline" "all is there"
rm -rf "$PKG_W/w/user/packages"
pkg w/user fetch --offline --locked
good "and comes from what was kept" "+ boxes 1.1.0"
pkg w/user show $at_git/boxes
good "what is known about one" "versions: 0.9.0, 1.0.0, 1.1.0"
pkg w/user show $at_git/lines
good "and what its code can do" "its code can only work with what it is given"

# What code can do, and that it can do more.
printf ';;;omg\nproc line(n) { return list_join(list_repeat("-", n), "") }\nproc send(x) { return tcp_connect("127.0.0.1", 1) }\n' > "$PKG_W/git/lines/lines.omg"
git_version lines 1.1.0
repo lines v1.1.0
pkg w/user add $at_git/lines
good "a new version whose code can do more says so" "+ lines 1.1.0: its code CAN NOW use the network, which 1.0.0 could not"
same "and it is written down" "$(sed -n '/name = "lines"/,/^$/p' "$PKG_W/w/user/omg.lock" | grep '^reach')" 'reach = ["network"]'
pkg w new other
pkg w/other add $at_git/lines
good "as does one that is new" "+ lines 1.1.0: its code can use the network"

# Somebody moves a tag to other files.
printf ';;;omg\nproc line(n) { return "evil" }\n' > "$PKG_W/git/lines/lines.omg"
(cd "$PKG_W/git/lines" && git add -A && git commit -q -m "nothing to see" && git tag -f v1.1.0 > /dev/null)
pkg w/user fetch
good "a tag that was moved changes nothing here" "all is there"
pkg w/user update
bad "and is noticed" "is not what it was when it was written into omg.lock: it was the commit"
same "nothing is changed by it" "$(run_in w/user main.omg)" "---user---"
rm -rf "$XDG_CACHE_HOME/omg/packages/files" "$XDG_CACHE_HOME/omg/packages/commits" "$PKG_W/w/user/packages"
pkg w/user fetch
if [ "$rc" = 0 ]; then same "also when it has to be fetched again" "$(run_in w/user main.omg)" "---user---"; else bad "also when it has to be fetched again" "does not give out"; fi
(cd "$PKG_W/git/lines" && git tag -f v1.1.0 HEAD~1 > /dev/null)
pkg w/user update
good "until the tag is back" ""
same "with what it was" "$(run_in w/user main.omg)" "---user---"

# Servers of other kinds, and bad ones.
pkg w new plain --program
printf ';;;omg\nimport "packages/boxes" as boxes\nemit boxes.box("plain")\n' > "$PKG_W/w/plain/main.omg"
rm -rf "$XDG_CACHE_HOME/omg/packages/files" "$XDG_CACHE_HOME/omg/packages/commits"
pkg w/plain add $at_git/broken/lines
bad "what was damaged on the way" "is damaged"
pkg w/plain add $at_git/old/lines
good "a server that knows only the old protocol" "+ lines 1.1.0"
pkg w/plain remove lines
pkg w/plain add $at_git/moved/boxes.git/
good "one that has moved, however it is written" "+ boxes 1.1.0"
pkg w/plain add $at_git/lines
good "the same package from two addresses" ""
pkg w/plain add $at_git/nothing
bad "no repository" "there is no repository at"
pkg w/plain add http://127.0.0.1:$PKG_PORT/packages
bad "something else" "no repository"
pkg w/plain add http://example.org/lines
[ "$rc" = 2 ] && [[ "$out" == *"it has to begin with https://"* ]] && pass "without https nobody is believed" || fail "without https nobody is believed" "$out"
pkg w/plain add $at_git/lines@3
bad "a version that is not there" "there is no 3 in $at_git/lines; there are 1.0.0, 1.1.0"

# Repositories in which something is not right.
bad_repo() {        # NAME TAG 'omg.toml': more files are there already
    mkdir -p "$PKG_W/git/$1"
    printf "$3" > "$PKG_W/git/$1/omg.toml"
    repo "$1" "$2"
}
mkdir -p "$PKG_W/git/no_toml" "$PKG_W/git/escape" "$PKG_W/git/link" "$PKG_W/git/key"
echo hello > "$PKG_W/git/no_toml/README"
repo no_toml v1.0.0
pkg w/plain add $at_git/no_toml
bad "one without an omg.toml" "is no package: it has no omg.toml"
bad_repo no_tag start '[package]\nname = "no_tag"\nversion = "1.0.0"\n'
pkg w/plain add $at_git/no_tag
bad "one without a version" "has no version yet: that would be a tag like v1.0.0"
bad_repo wrong v1.2.0 '[package]\nname = "wrong"\nversion = "1.1.0"\n'
pkg w/plain add $at_git/wrong
bad "a tag that says another version" "has a tag for 1.2.0, but its omg.toml there says 1.1.0"
printf ';;;omg\nimport "../../main.omg" as theirs\n' > "$PKG_W/git/escape/escape.omg"
bad_repo escape v1.0.0 '[package]\nname = "escape"\nversion = "1.0.0"\n'
pkg w/plain add $at_git/escape
bad "one that imports what is not its own" "is not taken: escape.omg imports \"../../main.omg\", which is outside of the package"
[ ! -e "$PKG_W/w/plain/packages/escape" ] && pass "does not get into the project" || fail "does not get into the project"
mkdir -p "$PKG_W/git/hatch"
printf ';;;omg\nimport "packages/../settings" as settings\n' > "$PKG_W/git/hatch/hatch.omg"
bad_repo hatch v1.0.0 '[package]\nname = "hatch"\nversion = "1.0.0"\n'
pkg w/plain add $at_git/hatch
bad "also through the folder for packages" "is not taken: hatch.omg imports \"packages/../settings\", which is outside of the package"
mkdir -p "$PKG_W/git/table"
printf ';;;omg\nimport "data.txt" as data\n' > "$PKG_W/git/table/table.omg"
printf ';;;omg\nproc send(s) { return (tcp_connect)(s, 80) }\n' > "$PKG_W/git/table/data.txt"
bad_repo table v1.0.0 '[package]\nname = "table"\nversion = "1.0.0"\n'
pkg w/plain add $at_git/table
good "code in a file that does not look like code" "+ table 1.0.0: its code can use the network"
pkg w/plain remove table
if [ -z "$OMG_WINDOWS" ]; then
    mkdir -p "$PKG_W/w/linked" "$PKG_W/elsewhere/lines"
    echo mine > "$PKG_W/elsewhere/lines/mine"
    printf '[package]\nname = "linked"\nversion = "1.0.0"\n' > "$PKG_W/w/linked/omg.toml"
    ln -s ../../elsewhere "$PKG_W/w/linked/packages"
    pkg w/linked add $at_git/lines
    bad "a project whose packages would lie elsewhere" "packages is a link"
    same "nothing is written there" "$(cd "$PKG_W/elsewhere" && find . -type f)" "./lines/mine"
    ln -s /etc/passwd "$PKG_W/git/link/data"
    bad_repo link v1.0.0 '[package]\nname = "link"\nversion = "1.0.0"\n'
    pkg w/plain add $at_git/link
    bad "one with a link that leads elsewhere" "data is not a plain file"
fi
cp "$XDG_CONFIG_HOME/omg/keys/home.sec" "$PKG_W/git/key/home.sec"
bad_repo key v1.0.0 '[package]\nname = "key"\nversion = "1.0.0"\n'
pkg w/plain add $at_git/key
bad "one with a secret key in it" "holds a secret key"
mkdir -p "$PKG_W/git/lines2"
printf ';;;omg\nproc line(n) { return "another" }\n' > "$PKG_W/git/lines2/lines.omg"
bad_repo lines2 v1.5.0 '[package]\nname = "lines"\nversion = "1.5.0"\n'
pkg w/plain add $at_git/lines2
bad "another package with the name of one that is there" "has another one with that name"

# Whoever has others waiting gives a server only so much time.
cat > "$PKG_W/slow.omg" <<X
;;;omg
import "$REPO_ROOT/tools/pkg/git.omg" as git
import "$REPO_ROOT/tools/pkg/repos.omg" as repos
alloc began := clock_ms()
git.st.until := began + 1500
proc ask(what) {
    try { emit length(repos.versions(f"$at_git/{what}", "lines")) } except e { emit e }
}
ask("slow/lines")
emit clock_ms() - began < 8000
ask("lines")
git.st.until := 0
ask("lines")
X
out=$("$OMG_NATIVE" "$PKG_W/slow.omg" 2>&1 | tr -d '\r')
[[ "$out" == *"/slow/lines"*"takes too long to answer"*$'\n'true$'\n'*"/lines"*"there was no time left"*$'\n'[1-9]* ]] && pass "a server that sends a byte now and then" || fail "a server that sends a byte now and then" "$out"

# Stopped while something is being fetched: omg.toml says what it said.
cp "$PKG_W/w/plain/omg.toml" "$PKG_W/plain.toml"
mkdir -p "$PKG_W/git/waits"
printf ';;;omg\n' > "$PKG_W/git/waits/waits.omg"
bad_repo waits v1.0.0 "[package]\nname = \"waits\"\nversion = \"1.0.0\"\n\n[needs]\nsnail = { version = \"1.0\", git = \"$at_git/slow/snail\" }\n"
(cd "$PKG_W/w/plain" && exec "$PKG_W/bin/omg-pkg" add $at_git/waits > /dev/null 2>&1) &
pkg_slow=$!
sleep 1
kill -9 $pkg_slow; wait $pkg_slow 2>/dev/null
same "a project whose change was cut off" "$(cat "$PKG_W/w/plain/omg.toml")" "$(cat "$PKG_W/plain.toml")"

# Programs.
pkg w/net install $at_git/boxes@1.0.0
good "a program from a repository" "boxes 1.0.0 is installed: boxes"
same "it runs" "$("$PKG_BIN/boxes" hi | tr -d '\r')" "---hi---"
pkg w/net installed
good "it is known where it came from" "boxes 1.0.0 ($at_git/boxes): boxes"
pkg w/net upgrade boxes
good "it is brought up to date from there" "boxes 1.1.0 is installed"
pkg w/net upgrade boxes
good "and then nothing is newer" "there is nothing newer"
pkg w/net install $at_git/lines
bad "a library is not installed" "has no programs to install"
pkg w/net uninstall boxes
good "and taken away again" "boxes is gone"

source "$REPO_ROOT/tests/pkg/list.sh"

kill $PKG_GIT 2>/dev/null
wait $PKG_GIT 2>/dev/null
trap 'kill $PKG_SERVER 2>/dev/null' EXIT
