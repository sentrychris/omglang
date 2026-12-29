#!/bin/bash
# SSH (tools/ssh): logging in to other computers, copying files, and letting others in.
#
#   1. The parts by themselves (tests/ssh/parts.omg): curves, key files, two ends of a
#      connection with somebody in between, and what lines of settings mean.
#   2. The programs against each other, over this computer's own network: ssh, scp and
#      sftp call a sshd that runs as whoever runs the tests.
#   3. sshd and people who mean no good: silent callers, broken messages.
#   4. OpenSSH against ours and ours against OpenSSH, where it is installed (CI has it).
#
# Passwords and other users need root's files: tests/os-ssh.sh does that inside OMG OS.
#
# Linux only, like OMG OS programs.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "SSH (tools/ssh)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    echo "  - skipped (Linux only)"
    end_suite
fi

W="$TMPDIR_TEST/ssh"
mkdir -p "$W/bin" "$W/written"
export USER="$(id -un)"
unset SSH_ASKPASS SSH_ASKPASS_REQUIRE SSH_AUTH_SOCK
SSH_PIDS=""

for part in ssh scp sftp ssh-keygen ssh-copy-id sshd sftp-server; do
    assert_eq "omg --check finds nothing wrong with $part" "" "$("$OMG_NATIVE" --check "tools/ssh/$part.omg" 2>&1)"
    assert_contains "$part builds" "built" "$("$OMG_NATIVE" --build "tools/ssh/$part.omg" "$W/bin/$part" 2>&1)"
done
for part in parts helper; do
    assert_contains "$part.omg builds" "built" "$("$OMG_NATIVE" --build "tests/ssh/$part.omg" "$W/$part" 2>&1)"
done

# Each line is a check of its own.
while IFS= read -r line; do
    case "$line" in
        *FAILED*|*Error*|*Traceback*|*"exit code "[1-9]*) fail "by itself: ${line%%: FAILED*}" "$line" ;;
        *) pass "by itself: $line" ;;
    esac
done < <("$W/parts" tests/ssh "$W/written" 2>&1; echo "it got to the end, exit code $?")

# === Keys ===================================================================
section "SSH: keys"
KG="$W/bin/ssh-keygen"
assert_eq "a new key" "0" "$("$KG" -q -t ed25519 -N '' -C 'one' -f "$W/one" < /dev/null; echo $?)"
assert_eq "only its owner can read it" "600 644" "$(stat -c %a "$W/one" "$W/one.pub" | xargs)"
assert_eq "its public half" "$(cut -d' ' -f1,2 "$W/one.pub")" "$("$KG" -y -f "$W/one" | cut -d' ' -f1,2)"
assert_eq "a key is not written over by accident" "$(cat "$W/one.pub")" "$("$KG" -q -t ed25519 -N '' -f "$W/one" < /dev/null > /dev/null 2>&1; cat "$W/one.pub")"
"$KG" -q -t ed25519 -N 'with a password' -C 'two' -f "$W/two" < /dev/null
assert_eq "a password is needed" "1" "$("$KG" -y -P 'another' -f "$W/two" < /dev/null > /dev/null 2>&1; echo $?)"
assert_eq "and fits" "$(cut -d' ' -f1,2 "$W/two.pub")" "$("$KG" -y -P 'with a password' -f "$W/two" 2>&1 | cut -d' ' -f1,2)"
"$KG" -q -p -P 'with a password' -N 'a new one' -f "$W/two" < /dev/null > /dev/null 2>&1
assert_eq "it can be changed" "$(cut -d' ' -f1,2 "$W/two.pub")" "$("$KG" -y -P 'a new one' -f "$W/two" 2>&1 | cut -d' ' -f1,2)"
"$KG" -q -t ed25519 -N '' -C 'three' -f "$W/three" < /dev/null
"$KG" -q -t ed25519 -N '' -C 'the computer' -f "$W/host" < /dev/null

# === Signatures of files ====================================================
# tests/ssh/signed has keys (the halves that everybody may know), signatures and lists of
# revoked keys that OpenSSH 9.6 has made.
section "SSH: signatures of files"
SIGNED="$REPO_ROOT/tests/ssh/signed"
kinds="ed25519 rsa-3072 ecdsa-256 ecdsa-384 ecdsa-521"
for kind in $kinds; do echo "$kind@example.org $(cut -d' ' -f1,2 "$SIGNED/$kind.pub")"; done > "$W/signers"
# about <option>... : what is said about the text, and how it ends
about() { "$KG" -Y "$@" < "$SIGNED/text" 2>&1; echo "$?"; }
for kind in $kinds; do
    assert_eq "OpenSSH's signature with $kind" "Good \"file\" signature for $kind@example.org with $(echo "${kind%-*}" | tr a-z A-Z) key $("$KG" -l -f "$SIGNED/$kind.pub" | cut -d' ' -f2)
0" "$(about verify -f "$W/signers" -I "$kind@example.org" -n file -s "$SIGNED/$kind.sig")"
    assert_eq "whose it is" "$kind@example.org" "$("$KG" -Y find-principals -f "$W/signers" -s "$SIGNED/$kind.sig" 2>&1)"
done
# refused <what> <the words> <option>...
refused() {
    local what="$1" words="$2" got
    shift 2
    got="$(about "$@")"
    if [[ "$got" == *"$words"* && "$got" != *Good* && "$got" != *$'\n'0 ]]; then pass "$what"; else fail "$what" "$got"; fi
}
refused "somebody else" "does not sign with this key" verify -f "$W/signers" -I rsa-3072@example.org -n file -s "$SIGNED/ed25519.sig"
refused "for another purpose" "is a signature for file" verify -f "$W/signers" -I ed25519@example.org -n git -s "$SIGNED/ed25519.sig"
refused "a revoked key" "revoked" verify -f "$W/signers" -r "$SIGNED/revoked-keys" -I ed25519@example.org -n file -s "$SIGNED/ed25519.sig"
refused "one that is revoked by its sum" "revoked" verify -f "$W/signers" -r "$SIGNED/revoked-sums" -I ecdsa-256@example.org -n file -s "$SIGNED/ecdsa-256.sig"
refused "one that is in a list of keys" "revoked" verify -f "$W/signers" -r "$SIGNED/rsa-3072.pub" -I rsa-3072@example.org -n file -s "$SIGNED/rsa-3072.sig"
refused "a list of revoked keys that is not there" "No such file" verify -f "$W/signers" -r "$W/none" -I ed25519@example.org -n file -s "$SIGNED/ed25519.sig"
assert_contains "another key is not revoked with them" "Good" "$(about verify -f "$W/signers" -r "$SIGNED/revoked-keys" -I ecdsa-256@example.org -n file -s "$SIGNED/ecdsa-256.sig")"
assert_eq "a changed text" "Could not verify signature.
255" "$(echo changed | "$KG" -Y verify -f "$W/signers" -I ed25519@example.org -n file -s "$SIGNED/ed25519.sig" 2> /dev/null; echo $?)"
for kind in $kinds; do
    # one letter in the middle of the numbers, and the end cut off
    at=$(($(wc -l < "$SIGNED/$kind.sig") - 2))
    sed "${at}s/^\(.\{9\}\)A/\1B/; ${at}s/^\(.\{9\}\)[^AB]/\1A/" "$SIGNED/$kind.sig" > "$W/changed.sig"
    sed "${at}d" "$SIGNED/$kind.sig" > "$W/short.sig"
    for part in changed short; do refused "$kind, $part" "ssh-keygen: " verify -f "$W/signers" -I "$kind@example.org" -n file -s "$W/$part.sig"; done
done
{
    echo "# who may sign"
    echo "*@example.org,!eve@example.org namespaces=\"git,file\" $(cat "$SIGNED/ed25519.pub")"
    echo "old valid-before=\"20200101\" $(cat "$SIGNED/ed25519.pub")"
    echo "new valid-after=\"20300101\" $(cat "$SIGNED/ed25519.pub")"
    echo "mail namespaces=\"mail\" $(cat "$SIGNED/ed25519.pub")"
    echo "ca cert-authority $(cat "$SIGNED/ed25519.pub")"
} > "$W/rules"
assert_contains "a pattern for names" "Good" "$(about verify -f "$W/rules" -I ada@example.org -n file -s "$SIGNED/ed25519.sig")"
for name in eve@example.org old new mail ca; do refused "the list keeps out $name" "does not sign with this key" verify -f "$W/rules" -I "$name" -n file -s "$SIGNED/ed25519.sig"; done
assert_contains "a key that counted at that time" "Good" "$(about verify -f "$W/rules" -O verify-time=20191231 -I old -n file -s "$SIGNED/ed25519.sig")"
assert_contains "without a list" "Good \"git\" signature with ED25519 key" "$(about check-novalidate -n git -s "$SIGNED/sha256.sig")"

cp "$SIGNED/text" "$W/text"
assert_eq "a signature of our own" "0" "$("$KG" -q -Y sign -f "$W/one" -n file "$W/text" 2>&1; echo $?)"
echo "me $(cat "$W/one.pub")" > "$W/me"
assert_contains "it is good" "Good \"file\" signature for me" "$(about verify -f "$W/me" -I me -n file -s "$W/text.sig")"
assert_eq "the same again" "$(cat "$W/text.sig")" "$("$KG" -q -Y sign -f "$W/one" -n file - < "$W/text" 2>&1)"
assert_eq "one that is there is not lost" "$(cat "$W/text.sig")" "$("$KG" -q -Y sign -f "$W/one" -n other "$W/text" < /dev/null > /dev/null 2>&1; cat "$W/text.sig")"
assert_contains "it does not sign with RSA" "ssh-keygen: " "$("$KG" -Y sign -f "$SIGNED/rsa-3072.pub" -n file "$W/me" < /dev/null 2>&1)"

# === The Service ============================================================
# ssh_begin <name> [setting...]: a sshd with these settings. PORT is where it is.
ssh_begin() {
    local name="$1" tries=0
    shift
    printf '%s\n' "Port 0" "ListenAddress 127.0.0.1" "HostKey $W/host" "PidFile none" "StrictModes no" "PermitRootLogin yes" "$@" \
        | grep -v '^PidFile' > "$W/$name.conf"
    grep -q '^AuthorizedKeysFile' "$W/$name.conf" || echo "AuthorizedKeysFile $W/allowed" >> "$W/$name.conf"
    : > "$W/$name.log"                  # the one before may have said where it is
    "$W/bin/sshd" -f "$W/$name.conf" > "$W/$name.log" 2>&1 &
    SSH_PID=$!
    SSH_PIDS="$SSH_PIDS $SSH_PID"
    until grep -q '^waiting at' "$W/$name.log" || [ $tries -ge 200 ]; do
        sleep 0.05
        tries=$((tries + 1))
    done
    PORT=$(sed -n 's/^waiting at .*://p' "$W/$name.log")
}
# The processes that a sshd has beside itself, and what they have started.
ssh_children() { local c; for c in $(pgrep -P "$1"); do ps -o pid=,etimes=,args= -p "$c"; pgrep -a -P "$c"; done; }

# The shell of whoever runs this decides whether they can log in at all.
SSH_SHELL=$(getent passwd "$USER" | cut -d: -f7)
case "$SSH_SHELL" in
    */false|*/nologin)
        echo "  - the rest is skipped: $USER cannot log in"
        end_suite
        ;;
esac

cat "$W/one.pub" > "$W/allowed"
ssh_begin main
HERE=$PORT MAIN=$SSH_PID
OPTIONS="-F none -o BatchMode=yes -o UserKnownHostsFile=$W/known"
S="within 30 $W/bin/ssh $OPTIONS -p $HERE -i $W/one"

section "SSH: ours to ours"
assert_eq "a server that nobody knows" "255 is not known here" \
    "$($S 127.0.0.1 true < /dev/null > "$W/out" 2>&1; echo "$?" "$(grep -o 'is not known here' "$W/out")")"
assert_eq "a new one is taken when that is asked for" "in" "$($S -o StrictHostKeyChecking=accept-new 127.0.0.1 'echo in' 2> /dev/null < /dev/null)"
assert_eq "and known from then on" "[127.0.0.1]:$HERE $(cut -d' ' -f1,2 "$W/host.pub")" "$(cat "$W/known")"
assert_eq "a command, and how it ends" "out|err|7" "$($S 127.0.0.1 'echo out; echo err >&2; exit 7' < /dev/null 2> "$W/err" | tr '\n' '|'; echo "$(cat "$W/err")|${PIPESTATUS[0]}")"
assert_eq "who is in" "$(id)" "$($S 127.0.0.1 id < /dev/null)"
assert_eq "what it knows of itself" "$USER $(getent passwd "$USER" | cut -d: -f6) $SSH_SHELL 127.0.0.1 $HERE" \
    "$($S 127.0.0.1 'echo $USER $HOME $SHELL ${SSH_CONNECTION% *} ${SSH_CONNECTION##* }' < /dev/null | awk '{print $1, $2, $3, $4, $NF}')"
assert_eq "nothing of the service's own" "" "$(SECRET=1 $S 127.0.0.1 'echo $SECRET$OMG_NATIVE' < /dev/null)"
assert_eq "what somebody types" "got words, and then the end" "$(echo words | $S 127.0.0.1 'read a; read b || echo "got $a, and then the end"')"
assert_eq "a command that a signal ends" "255 KILL" "$($S 127.0.0.1 'kill -KILL $$' < /dev/null > "$W/out" 2>&1; echo "$?" "$(grep -o 'KILL' "$W/out")")"
assert_eq "that is said after all that the command has said" "aassh: over there the command was ended by the signal KILL" \
    "$($S 127.0.0.1 'head -c 300000 /dev/zero | tr "\0" a; kill -KILL $$' < /dev/null 2>&1 | { sleep 1; tail -c 59; })"
assert_eq "only words about the language come along" "de " "$(LC_WORDS=de EVIL=x $S -o SendEnv=LC_WORDS -o SetEnv=EVIL=y 127.0.0.1 'echo $LC_WORDS $EVIL' < /dev/null) "
head -c 8000000 /dev/urandom > "$W/data"
SUM=$(md5sum < "$W/data")
assert_eq "8 MB from there" "$SUM" "$($S 127.0.0.1 "cat $W/data" < /dev/null | md5sum)"
assert_eq "8 MB to there" "$SUM" "$($S 127.0.0.1 md5sum < "$W/data")"
assert_eq "nobody reads what it says" "y" "$($S 127.0.0.1 yes < /dev/null 2> /dev/null | head -1)"
assert_eq "a key that is not allowed" "255" "$(within 30 "$W/bin/ssh" $OPTIONS -p "$HERE" -i "$W/three" 127.0.0.1 true < /dev/null > /dev/null 2>&1; echo $?)"
assert_eq "somebody who is not there" "255" "$($S nobody-like-that@127.0.0.1 true < /dev/null > /dev/null 2>&1; echo $?)"

assert_eq "a terminal: its size, Ctrl-C, another size, and the end" "30 100
interrupted
40 120
[9]" "$(within 40 "$W/helper" terminal -e 100 '^C' -e interrupted 'size 40 120' -- "$W/bin/ssh" $OPTIONS -p "$HERE" -i "$W/one" -t 127.0.0.1 \
    "stty -echo -echoctl; trap 'echo interrupted' INT; stty size; sleep 20; until stty size | grep 120; do sleep 0.1; done; exit 9" 2>&1 | grep -v '^$')"
# The settings of the terminal here come first: later they would undo what the command has set.
ssh_begin many "MaxStartups 100"
# What is no such answer is shown as it came.
quiet_one() {
    local said
    said=$("$W/helper" terminal -- "$W/bin/ssh" -F none -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$W/many" -p "$PORT" -i "$W/one" -t 127.0.0.1 "stty -echo; sleep 0.2; stty -a | grep -o -- '-*echo '" 2>&1)
    grep -o -- '-*echo ' <<< "$said" || echo "nothing but: $(tr '\n' '|' <<< "$said")"
}
export -f quiet_one
assert_eq "a command that hides what is typed hides it, 64 times" "64 -echo" \
    "$(export W PORT; seq 64 | within 60 xargs -P 16 -I{} bash -c quiet_one | sort | uniq -c | xargs -d '\n' echo | sed 's/^ *//; s/ *$//')"
# Another ssh writes the key down while this one asks what is known: nothing the first two
# times, then the key. A third look would take it for another key than the server's.
mkfifo "$W/pipe"
(: > "$W/pipe"; sleep 0.3; : > "$W/pipe"; sleep 0.3; cat "$W/many" > "$W/pipe") & SSH_WRITER=$!
assert_eq "two that call a new server at once do not get in each other's way" "is not known here" \
    "$(within 30 "$W/bin/ssh" -F none -o BatchMode=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$W/pipe" -p "$PORT" -i "$W/one" 127.0.0.1 true < /dev/null 2>&1 | grep -o 'is not known here\|another kind of key')"
kill $SSH_WRITER 2> /dev/null
assert_contains "~. ends it from here" "was closed from here
[255]" "$(within 40 "$W/helper" terminal -e ready $'^M~.' -- "$W/bin/ssh" $OPTIONS -p "$HERE" -i "$W/one" -t 127.0.0.1 'echo ready; sleep 20' 2>&1)"
echo "[127.0.0.1]:$HERE $(cut -d' ' -f1,2 "$W/three.pub")" > "$W/wrong"
assert_eq "a server with another key than before is refused" "255" \
    "$(within 30 "$W/bin/ssh" -F none -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$W/wrong" -p "$HERE" -i "$W/one" 127.0.0.1 true < /dev/null > "$W/out" 2>&1; echo $?)"

section "SSH: files"
mkdir -p "$W/tree/inside"
echo eins > "$W/tree/one"
echo zwei > "$W/tree/zwei worte"
cp "$W/data" "$W/tree/inside/data"
chmod 750 "$W/tree/one"
touch -d '2020-02-02 02:02:02' "$W/tree/one"
C="within 60 $W/bin/scp -q $OPTIONS -P $HERE -i $W/one"
assert_eq "scp takes a tree there" "0" "$($C -rp "$W/tree" "127.0.0.1:$W/there"; echo $?)"
assert_eq "and back" "0" "$($C -rp "127.0.0.1:$W/there" "$W/back"; echo $?)"
assert_eq "nothing is missing" "" "$(diff -r "$W/tree" "$W/back" 2>&1)"
assert_eq "rights and times too" "750 1580608922" "$(TZ=UTC stat -c '%a %Y' "$W/back/one" | sed "s/$(date -d '2020-02-02 02:02:02' +%s)/1580608922/")"
assert_eq "patterns are looked up over there" "one zwei worte" "$(mkdir "$W/some"; $C "127.0.0.1:$W/tree/*e*" "$W/some" 2> /dev/null; ls "$W/some" | xargs)"
assert_eq "what is not there" "1" "$($C "127.0.0.1:$W/nothing" "$W/x" 2> /dev/null; echo $?)"
assert_eq "sftp" "eins
0" "$(printf 'cd %s\nmkdir new\nput %s new/first\nrename new/first new/second\nchmod 600 new/second\nget new/second %s\nrm new/second\nrmdir new\n' \
    "$W/there" "$W/tree/one" "$W/again" | within 60 "$W/bin/sftp" -q -b - $OPTIONS -P "$HERE" -i "$W/one" 127.0.0.1 > "$W/out" 2>&1; code=$?; cat "$W/again"; echo $code)"
assert_eq "and it has cleaned up" "inside one zwei worte" "$(ls "$W/there" | xargs)"
head -c 3000000 "$W/data" > "$W/part"
assert_eq "sftp goes on where it stopped" "$SUM" "$(echo "reget $W/data $W/part" | within 60 "$W/bin/sftp" -q -b - $OPTIONS -P "$HERE" -i "$W/one" 127.0.0.1 > "$W/out" 2>&1; md5sum < "$W/part")"

section "SSH: other connections through this one"
# The neighbours of the port assigned to sshd may already be in use.
# Let the kernel choose for the local forwards and the proxy as well.
"$W/bin/ssh" $OPTIONS -p "$HERE" -i "$W/one" -o ServerAliveInterval=1 -o ExitOnForwardFailure=yes -v -N \
    -L "0:127.0.0.1:$HERE" -L "127.0.0.1:0:127.0.0.1:$HERE" -R "0:127.0.0.1:$HERE" -D "127.0.0.1:0" \
    127.0.0.1 < /dev/null > "$W/forward.log" 2>&1 &
FORWARD=$!
SSH_PIDS="$SSH_PIDS $FORWARD"
tries=0
until grep -q 'over there leads to' "$W/forward.log" || [ $tries -ge 100 ] || ! kill -0 "$FORWARD" 2>/dev/null; do sleep 0.1; tries=$((tries + 1)); done
# The local listeners are set up before the reply for -R. Ignore the
# optional IPv6 address of the first -L.
mapfile -t listeners < <(sed -n 's/^ssh: waiting at 127\.0\.0\.1:\([0-9]*\)$/\1/p' "$W/forward.log")
assert_eq "both local forwards and the proxy are listening" 3 "${#listeners[@]}"
ssh_by() { within 30 "$W/bin/ssh" $OPTIONS -o HostKeyAlias=main -o StrictHostKeyChecking=accept-new -p "$1" -i "$W/one" 127.0.0.1 "echo by $2" < /dev/null 2> /dev/null; }
assert_eq "a port here that leads there" "by L" "$(ssh_by "${listeners[1]:-0}" L)"
assert_eq "a port there that leads here" "by R" "$(ssh_by "$(sed -n 's/.*port \([0-9]*\) over there.*/\1/p' "$W/forward.log")" R)"
assert_eq "a proxy" "SSH-2.0-OMG_1.0" "$(within 30 "$W/helper" socks "${listeners[2]:-0}" localhost "$HERE")"
assert_contains "a port where nobody is" "refused" "$(within 30 "$W/helper" socks "${listeners[2]:-0}" 127.0.0.1 1)"
kill $FORWARD
wait $FORWARD 2> /dev/null
printf 'Host first\n HostName 127.0.0.1\n Port %s\nHost second\n HostName 127.0.0.1\n Port %s\n ProxyJump first\nHost *\n IdentityFile %s\n UserKnownHostsFile %s\n BatchMode yes\n' \
    "$HERE" "$HERE" "$W/one" "$W/known" > "$W/config"
assert_eq "over another computer, by the settings" "there" "$(within 40 "$W/bin/ssh" -F "$W/config" second 'echo there' < /dev/null 2>&1)"
# The address of a repository or a link may have somebody else's words in it.
printf 'Host *.example\n    ProxyCommand echo %%h %%r >&2\n' > "$W/proxy"
through() { (cd "$W" && within 30 "$W/bin/ssh" -F "$W/proxy" "$@" true < /dev/null 2>&1 | head -1); }
assert_eq "names go into the command for the way there" "a-1.example DOMAINada" "$(through -l 'DOMAIN\ada' a-1.example)"
through '$(touch made).example' > /dev/null
through 'a;touch made;.example' > /dev/null
through -l '`touch made`' a.example > /dev/null
through $'x\ntouch made #@a.example' > /dev/null
assert_eq "but no commands of their own" "" "$(ls "$W/made" 2> /dev/null)"

section "SSH: who gets in, and what they may do"
# ssh_with <options before the key> <ssh's arguments...>
ssh_with() {
    echo "$1$(cat "$W/one.pub")" > "$W/allowed"
    shift
    $S "$@" < /dev/null 2>&1
    echo "[$?]"
}
assert_eq "one command only" "only this, not id
[0]" "$(ssh_with 'command="echo only this, not $SSH_ORIGINAL_COMMAND" ' 127.0.0.1 id)"
assert_contains "no terminal and no ports" "not permitted
[255]" "$(ssh_with 'restrict ' -W "127.0.0.1:$HERE" 127.0.0.1)"
assert_contains "not from elsewhere" "[255]" "$(ssh_with 'from="10.0.0.0" ' 127.0.0.1 id)"
assert_contains "an option that nobody knows" "[255]" "$(ssh_with 'only-on-sundays ' 127.0.0.1 id)"
assert_eq "without any" "in
[0]" "$(ssh_with '' 127.0.0.1 'echo in')"

mkdir -p "$W/keys"
cat "$W/one.pub" > "$W/keys/mine"
ssh_begin strict "StrictModes yes" "AuthorizedKeysFile $W/keys/mine"
sed -i '/^StrictModes no/d' "$W/strict.conf"
kill $SSH_PID
ssh_again() {
    : > "$W/strict.log"
    "$W/bin/sshd" -f "$W/strict.conf" "$@" > "$W/strict.log" 2>&1 &
    SSH_PID=$!
    SSH_PIDS="$SSH_PIDS $SSH_PID"
    local tries=0
    until grep -q '^waiting at' "$W/strict.log" || [ $tries -ge 200 ]; do sleep 0.05; tries=$((tries + 1)); done
    PORT=$(sed -n 's/^waiting at .*://p' "$W/strict.log")
}
ssh_again
T="within 30 $W/bin/ssh $OPTIONS -o StrictHostKeyChecking=accept-new -i $W/one"
chmod 666 "$W/keys/mine"
$T -p "$PORT" 127.0.0.1 true < /dev/null > /dev/null 2>&1
assert_contains "a list of keys that others can write does not count" "$W/keys/mine does not count" "$(cat "$W/strict.log")"
kill $SSH_PID
ssh_again -o "DenyUsers $USER" -o "StrictModes no"
assert_eq "somebody who is not wanted" "255" "$($T -p "$PORT" 127.0.0.1 true < /dev/null > /dev/null 2>&1; echo $?)"
kill $SSH_PID
ssh_again -o "DenyUsers somebody-else" -o "DenyUsers $USER" -o "StrictModes no"
assert_eq "nor when that is in a second line" "255" "$($T -p "$PORT" 127.0.0.1 true < /dev/null > /dev/null 2>&1; echo $?)"
kill $SSH_PID
# Whoever may only do one thing can still write their own list of keys.
ssh_again -o "ForceCommand echo only this" -o "StrictModes no"
echo "command=\"echo what I want\" $(cat "$W/one.pub")" > "$W/keys/mine"
assert_eq "the command of the computer counts before that of a key" "only this" "$($T -p "$PORT" 127.0.0.1 id < /dev/null 2> /dev/null)"
cat "$W/one.pub" > "$W/keys/mine"
kill $SSH_PID
for wrong in "Nonsense yes" "PermitEmptyPasswords yes" "PermitRootLogin maybe" "MaxAuthTries many" "Port 99999" "Match User ada" "DenyUsers ada eve@10.0.0.1" "DenyGroups a,b"; do
    echo "$wrong" > "$W/wrong.conf"
    assert_eq "a setting that makes no sense: $wrong" "1" "$("$W/bin/sshd" -t -f "$W/wrong.conf" -h "$W/host" > "$W/out" 2>&1; echo $?)"
done

section "SSH: callers who mean no good"
ssh_begin small "LoginGraceTime 2" "MaxStartups 6"
assert_eq "ten who say nothing from one address" "3 taken, and not for long" "$(within 60 "$W/helper" silent "$PORT" 10)"
assert_eq "and then others get in again" "in" "$($T -p "$PORT" 127.0.0.1 'echo in' < /dev/null 2> /dev/null)"
kill $SSH_PID
if command -v python3 > /dev/null; then
    ssh_begin full "MaxStartups 4"
    python3 -c '
import socket, sys, time
held = []
for i in range(4):
    s = socket.socket()
    s.bind((f"127.0.1.{i % 2 + 1}", 0))
    s.connect(("127.0.0.1", int(sys.argv[1])))
    s.recv(5)
    held.append(s)
print("all places are taken", flush=True)
time.sleep(30)' "$PORT" > "$W/held" 2>&1 &
    holder=$!
    tries=0
    until [ -s "$W/held" ] || [ $tries -ge 200 ]; do sleep 0.05; tries=$((tries + 1)); done
    assert_eq "two addresses that say nothing do not keep a third one out" "all places are taken, in" \
        "$(cat "$W/held"), $($T -p "$PORT" 127.0.0.1 'echo in' < /dev/null 2> /dev/null)"
    kill $holder $SSH_PID
fi
assert_eq "the time does not tell which names there are" "late, late" "$(within 30 "$W/helper" unknown "$HERE" "$USER" nobody-like-that)"
# The service listens with root's rights for those who want ports of this computer.
ssh_begin wide "GatewayPorts yes"
assert_eq "nobody has it listen at a place in the files" "yes no no yes" "$(within 30 "$W/helper" listen "$PORT" "$W/one" 127.0.0.1 "unix:$W/socket" "$W/socket" localhost)$(ls "$W/socket" 2> /dev/null)"
kill $SSH_PID
ssh_begin words "PerSourcePenalties no"
# The work for a password grows with the square of its length. Who cannot read /etc/shadow
# takes none, and ends the connection.
assert_eq "a password of 25,000 letters keeps nobody busy" "soon" "$(within 60 "$W/helper" login "$PORT" nobody-like-that password 25000 | sed 's/.*, //')"
within 60 "$W/helper" login "$PORT" $'eve\nroot is in from 10.0.0.1:22, with a password' other 1 > /dev/null
within 60 "$W/helper" login "$PORT" "$(printf '%0100000d' 0)" other 1 > /dev/null
assert_eq "nobody writes lines of their own into the log" "eve?root is in from 10.0.0.1:22, with a password from 127.0.0.1 was not let in (other)" \
    "$(grep 'root is in' "$W/words.log" | sed 's/\(127.0.0.1\):[0-9]*/\1/')"
assert_eq "nor long ones" "" "$(grep '.\{1000\}' "$W/words.log" | cut -c1-100)"
kill $SSH_PID
assert_eq "150 who say broken things" "some got in" "$(within 300 "$W/helper" broken "$HERE" "$W/one" 1 150)"
# On a busy computer some of them are still busy with the last words of those. While they are,
# nobody else from this address gets in.
tries=0
until [ -z "$(ssh_children $MAIN)" ] || [ $tries -ge 200 ]; do sleep 0.1; tries=$((tries + 1)); done
assert_eq "20 who are in and say odd things" "20 got in" "$(within 300 "$W/helper" broken "$HERE" "$W/one" 2 20 in)"
assert_eq "it still lets others in" "in" "$($S 127.0.0.1 'echo in' < /dev/null 2>&1)"
sleep 1
assert_eq "and nothing of them is left" "" "$(ssh_children $MAIN)"
assert_eq "no mistake of the program itself" "" "$(grep -E 'Error|Traceback|expects|undefined' "$W/main.log" | head -5)"
kill -TERM $MAIN
wait $MAIN 2> /dev/null
assert_eq "it ends when it is told to" "0" "$?"

# === OpenSSH ================================================================
section "SSH: with OpenSSH"
if ! command -v ssh > /dev/null || ! command -v sftp > /dev/null; then
    echo "  - skipped (no OpenSSH here)"
else
    ssh_begin main
    HERE=$PORT
    O="-F none -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=$W/known-open -o IdentitiesOnly=yes -i $W/one"
    for cipher in chacha20-poly1305@openssh.com aes256-gcm@openssh.com aes128-gcm@openssh.com aes256-ctr aes192-ctr aes128-ctr; do
        assert_eq "its ssh, $cipher" "$SUM" "$(within 60 ssh $O -p "$HERE" -c $cipher -o RekeyLimit=3M 127.0.0.1 md5sum < "$W/data" 2>> "$W/open.err")"
    done
    for way in mlkem768x25519-sha256 curve25519-sha256 ecdh-sha2-nistp256 ecdh-sha2-nistp384 ecdh-sha2-nistp521; do
        # OpenSSH has the first one from 9.9 on
        ssh -Q kex | grep -q -x "$way" || continue
        assert_eq "its ssh, $way" "in" "$(within 60 ssh $O -p "$HERE" -o KexAlgorithms=$way 127.0.0.1 'echo in' < /dev/null 2>> "$W/open.err")"
    done
    assert_eq "its scp, there and back" "" "$(within 60 scp -q -rp $O -P "$HERE" "$W/tree" "127.0.0.1:$W/there2" 2>&1; within 60 scp -q -rp $O -P "$HERE" "127.0.0.1:$W/there2" "$W/back2" 2>&1; diff -r "$W/tree" "$W/back2" 2>&1)"
    if command -v ssh-keygen > /dev/null; then
        assert_eq "it reads our keys" "$(cut -d' ' -f1,2 "$W/two.pub")" "$(ssh-keygen -y -P 'a new one' -f "$W/two" 2>&1 | cut -d' ' -f1,2)"
        # signatures of files, there and back
        ssh-keygen -q -Y sign -f "$W/one" -n other - < "$W/text" > "$W/theirs.sig" 2> /dev/null
        assert_contains "ours takes its signature" "Good" "$("$KG" -Y verify -f "$W/me" -I me -n other -s "$W/theirs.sig" < "$W/text" 2>&1)"
        assert_contains "it takes ours" "Good \"file\" signature for me" "$(ssh-keygen -Y verify -f "$W/me" -I me -n file -s "$W/text.sig" < "$W/text" 2>&1)"
        # keys that ours only check
        for kind in rsa:3072 ecdsa:256 ecdsa:384 ecdsa:521; do
            ssh-keygen -q -t "${kind%:*}" -b "${kind#*:}" -N '' -f "$W/${kind/:/-}" < /dev/null
            cat "$W/${kind/:/-}.pub" >> "$W/allowed"
            assert_eq "its $kind key lets somebody in" "in" "$(within 60 ssh ${O% *} "$W/${kind/:/-}" -p "$HERE" 127.0.0.1 'echo in' < /dev/null 2>&1 | tail -1)"
        done
    fi
    kill $SSH_PID

    SSHD=$(command -v sshd || ls /usr/sbin/sshd 2> /dev/null)
    if [ -z "$SSHD" ]; then
        echo "  - its server is not here"
    else
        [ "$(id -u)" = 0 ] && mkdir -p /run/sshd
        for kind in one rsa-3072 ecdsa-256 ecdsa-384 ecdsa-521; do
            [ -f "$W/$kind" ] || continue
            HERE=$((20000 + RANDOM % 12000))
            printf '%s\n' "Port $HERE" "ListenAddress 127.0.0.1" "HostKey $W/$kind" "PidFile $W/open.pid" "StrictModes no" "PermitRootLogin yes" \
                "AuthorizedKeysFile $W/allowed" "UsePAM no" "Subsystem sftp internal-sftp" > "$W/open.conf"
            "$SSHD" -D -f "$W/open.conf" -E "$W/open.log" &
            SSH_PIDS="$SSH_PIDS $!"
            tries=0
            until grep -q listening "$W/open.log" 2> /dev/null || [ $tries -ge 100 ]; do sleep 0.05; tries=$((tries + 1)); done
            rm -f "$W/known-$kind"
            T="$W/bin/ssh -F none -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=$W/known-$kind -p $HERE -i $W/one"
            assert_eq "our ssh and its server with the key $kind" "in
5" "$(within 60 $T 127.0.0.1 'echo in; exit 5' < /dev/null 2> "$W/err"; echo $?)"
            if [ $kind = one ]; then
                for cipher in chacha20-poly1305@openssh.com aes256-gcm@openssh.com aes128-gcm@openssh.com aes256-ctr aes192-ctr aes128-ctr; do
                    assert_eq "its server, $cipher" "$SUM" "$(within 60 $T -c $cipher 127.0.0.1 md5sum < "$W/data" 2>&1)"
                done
                assert_eq "our scp and its server" "" "$(P="-q -rp -F none -o BatchMode=yes -o UserKnownHostsFile=$W/known-$kind -P $HERE -i $W/one"; \
                    within 60 "$W/bin/scp" $P "$W/tree" "127.0.0.1:$W/there3" 2>&1; within 60 "$W/bin/scp" $P "127.0.0.1:$W/there3" "$W/back3" 2>&1; diff -r "$W/tree" "$W/back3" 2>&1)"
            fi
            kill "$(cat "$W/open.pid")" 2> /dev/null
            rm -f "$W/open.log"
        done
    fi
fi
kill $SSH_PIDS 2> /dev/null
