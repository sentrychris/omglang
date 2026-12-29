#!/bin/bash
# git (tools/git): what it prints and what it leaves behind.
#
#   tests/git.sh                 plays every script in tests/git/scripts with our
#                                git, line by line, and compares
#   tests/git.sh --system NAME   writes NAME.expected with the git of this
#                                machine, and NAME.differs with where ours is
#                                different: read that one before you commit it
#                                (SSH_KEYGEN=FILE: the ssh-keygen of OpenSSH, for the
#                                scripts sign1 to sign3, if it is not in /usr/bin)
#
# NAME.expected is what git 2.43.0 printed on Ubuntu 24.04. NAME.differs is, as
# diff prints it, where ours says something else on purpose: mostly messages in
# words of our own. Linux only.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "git (tools/git)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    echo "  - skipped (Linux only)"
    end_suite
fi

OURS="$TMPDIR_TEST/git"
SCRIPTS=tests/git/scripts

assert_eq "omg --check finds nothing wrong" "" "$("$OMG_NATIVE" --check tools/unix/git.omg 2>&1)"
assert_eq "git builds" "" "$("$OMG_NATIVE" --build tools/unix/git.omg "$OURS" 2>&1 > /dev/null)"
assert_eq "ssh-keygen builds, which signs for it" "" "$("$OMG_NATIVE" --build tools/ssh/ssh-keygen.omg "$TMPDIR_TEST/ssh-keygen" 2>&1 > /dev/null)"

assert_eq "all of git sees the same host in an address" "https://one.example/x.git: one.example
https://ada@one.example:8443/x.git: one.example:8443
https://ada:a%2Fb@one.example/x.git: one.example
https://one.example?@two.example/x.git: one.example
https://one.example#@two.example/x.git: one.example
https://one.example/@two.example/x.git: one.example
https://a@b@one.example/x.git: one.example
https://ada@one.example?@two.example/x.git: one.example" "$("$OMG_NATIVE" tests/git/hosts.omg 2>&1)"

# the same keys each time, so that what is signed has the same name each time
KEYS="$TMPDIR_TEST/keys"
mkdir -p "$KEYS"
"$OMG_NATIVE" tests/git/key.omg "$KEYS/ada" 1 ada && "$OMG_NATIVE" tests/git/key.omg "$KEYS/bob" 2 bob

# play <git> <ssh-keygen> <name> <to>
play() { mkdir -p "$TMPDIR_TEST/$4" && bash tests/git/play.sh "$1" "$SCRIPTS/$3.sh" "$TMPDIR_TEST/$4/$3" "$KEYS" "$2" > "$TMPDIR_TEST/$4/$3.txt" 2>&1; }

if [ "${1:-}" = "--system" ]; then
    shift
    for name in "$@"; do
        play "$(PATH=/usr/local/bin:/usr/bin:/bin command -v git)" "${SSH_KEYGEN:-/usr/bin/ssh-keygen}" "$name" system
        play "$OURS" "$TMPDIR_TEST/ssh-keygen" "$name" ours
        cp "$TMPDIR_TEST/system/$name.txt" "$SCRIPTS/$name.expected"
        diff -a "$SCRIPTS/$name.expected" "$TMPDIR_TEST/ours/$name.txt" > "$SCRIPTS/$name.differs" && rm "$SCRIPTS/$name.differs"
        echo "  wrote $SCRIPTS/$name.expected"
    done
    exit 0
fi

export OURS SCRIPTS TMPDIR_TEST KEYS
export -f play
names=$(cd "$SCRIPTS" && ls -- *.sh | sed 's/\.sh$//')
# shellcheck disable=SC2016
echo "$names" | xargs -P "${OMG_TEST_JOBS:-$(nproc 2> /dev/null || echo 2)}" -I{} bash -c 'play "$OURS" "$TMPDIR_TEST/ssh-keygen" {} ours'
for name in $names; do
    differs="$SCRIPTS/$name.differs"
    assert_eq "$name: $(grep -c '^\$ ' "$SCRIPTS/$name.expected") lines as git prints them" \
        "$(cat "$differs" 2> /dev/null)" "$(diff -a "$SCRIPTS/$name.expected" "$TMPDIR_TEST/ours/$name.txt")"
done

# every command that the help names is there and says how it is used
assert_eq "each command of git help -a answers -h" "" "$(
    "$OURS" help -a | sed -n 's/^ \{2,\}\([a-z][a-z-]*\) .*/\1/p' > "$TMPDIR_TEST/all"
    if [ "$(wc -l < "$TMPDIR_TEST/all")" -lt 100 ]; then echo "the help names only $(wc -l < "$TMPDIR_TEST/all")"; fi
    while read -r one; do
        "$OURS" "$one" -h < /dev/null 2>&1 | grep -q '^usage: git' || echo "$one"
        # and outside of a repository, or in one that is not used
        (cd / && "$OURS" "$one" -h < /dev/null 2>&1 | grep -q '^usage: git') || echo "$one, outside"
    done < "$TMPDIR_TEST/all")"

end_suite
