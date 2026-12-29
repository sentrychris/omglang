#!/bin/bash
# Mail (tools/mail).
#
#   1. Reading and writing mails: what Python's email package writes is read, and what is
#      written here is read by it (tests/mail/compare.py, written.py).
#   2. IMAP and SMTP with a server that is made up (tests/mail/server.py), and with others that
#      can do less.
#   3. Servers that break or do not mean well (tests/mail/moods.omg).
#   4. The postman, who fetches and sends for the window and the commands
#      (tests/mail/postman.omg).
#   5. Somebody at the window (tests/mail/window.omg), with the real browser for designed mails.
#   6. Other programs that have a mail to send, and the command `mail` (tests/mail/hand.omg).
#   7. Looking for words in the mails that are here (tests/mail/seek.omg).
#   8. Signed and encrypted mails, both ways with openssl and GnuPG: kinds of keys and ciphers
#      (tests/mail/ciphers.py), whole mails and damaged ones (tests/mail/vault.py), the samples of
#      RFC 9580, and somebody at the window (tests/mail/sealing.omg).
#
# Nothing here has ever been near the account of a person. Beside this it was tried by hand
# with Dovecot and Postfix (tools/mail/README.md).
#
# Linux only, like OMG OS programs. The servers need Python and openssl. Without gpg the half of 8 that
# is about OpenPGP is left out, but for the samples and the window.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Mail (tools/mail)"

if ! omg_linux; then
    echo "  - skipped (Linux only)"
    end_suite
fi

W="$TMPDIR_TEST/mail"
mkdir -p "$W/bin" "$W/home"
export HOME="$W/home" TZ=UTC LANG=C.UTF-8
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_RUNTIME_DIR OMG_MAIL OMG_MAIL_ACCOUNTS OMG_KEYS DISPLAY LC_ALL

PARTS=(tests/mail/{show,write,imap,smtp,moods,postman,window,hand,seek,vault,sealing,ciphers,samples} tools/mail/mail tools/keys/keys tools/browser/browser)
JOBS=""
for part in "${PARTS[@]}"; do
    ("$OMG_NATIVE" --check "$part.omg" > "$W/bin/${part##*/}.check" 2>&1
    "$OMG_NATIVE" --build "$part.omg" "$W/bin/${part##*/}" > "$W/bin/${part##*/}.build" 2>&1) &
    JOBS="$JOBS $!"
done
wait $JOBS
for part in "${PARTS[@]}"; do
    assert_eq "omg --check finds nothing wrong with $part" "" "$(cat "$W/bin/${part##*/}.check")"
    assert_contains "$part builds" "built" "$(cat "$W/bin/${part##*/}.build")"
done

mv "$W/bin/mail" "$W/bin/omg-mail"
ln -s omg-mail "$W/bin/mail"

if ! command -v python3 > /dev/null || ! command -v openssl > /dev/null; then
    echo "  - the rest is skipped (it needs python3 and openssl)"
    end_suite
fi

# ml_with <name> <words for the server> <command>...: runs it with a server of its own, and
# FOLDER, PORT-imaps and so on in it are filled in. What it says goes to $W/<name>.out.
ml_with() {
    local d="$W/$1" out="$W/$1.out" words="$2" i line
    shift 2
    mkdir -p "$d"
    python3 -I tests/mail/server.py "$d" $words > "$d/server" 2>&1 &
    local server=$!
    for ((i = 0; i < 200; i++)); do [ -f "$d/ports" ] && break; sleep 0.1; done
    line=("${@//FOLDER/$d}")
    for i in "${!line[@]}"; do
        case "${line[$i]}" in PORT-*) line[$i]="$(sed -E "s/.*\"${line[$i]#PORT-}\": ([0-9]+).*/\1/" "$d/ports")" ;; esac
    done
    mkdir -p "$d/home"
    HOME="$d/home" OMG_MAIL="$d/box" OMG_KEYS="$d/keys" OMG_BROWSER="$W/bin/browser" timeout 300 "${line[@]}" > "$out" 2>&1 || echo "exit code $?" >> "$out"
    touch "$d/stop"
    wait $server
}

ALL=UIDPLUS,MOVE,IDLE,CONDSTORE,LITERAL+,SASL-IR,SPECIAL-USE,LIST-EXTENDED,AUTH=PLAIN
JOBS=""
(python3 -I tests/mail/compare.py "$W/bin/show" 500 > "$W/compare.out" 2>&1) & JOBS="$JOBS $!"
(python3 -I tests/mail/written.py "$W/bin/write" 500 > "$W/written.out" 2>&1) & JOBS="$JOBS $!"
(OMG_MAIL="$W/seek" timeout 60 "$W/bin/seek" > "$W/seek.out" 2>&1) & JOBS="$JOBS $!"
(python3 -I tests/mail/vault.py "$W/bin/vault" "$W/sealed" 400 > "$W/sealed.out" 2>&1) & JOBS="$JOBS $!"
KINDS="smime"
command -v gpg > /dev/null && KINDS="smime pgp"
for kind in $KINDS; do (python3 -I tests/mail/ciphers.py $kind "$W/bin/ciphers" "$W/$kind" > "$W/$kind.out" 2>&1) & JOBS="$JOBS $!"; done
ml_with imap-tls "" "$W/bin/imap" PORT-imaps tls ada FOLDER/pw & JOBS="$JOBS $!"
ml_with imap-start "" "$W/bin/imap" PORT-imap starttls ada FOLDER/pw & JOBS="$JOBS $!"
ml_with imap-less "--without $ALL" "$W/bin/imap" PORT-imaps tls ada FOLDER/pw & JOBS="$JOBS $!"
ml_with imap-uid "--without UIDPLUS" "$W/bin/imap" PORT-imaps tls ada FOLDER/pw & JOBS="$JOBS $!"
ml_with smtp-tls "" "$W/bin/smtp" PORT-smtps tls PORT-imaps ada FOLDER/pw & JOBS="$JOBS $!"
ml_with smtp-start "--without AUTH=PLAIN" "$W/bin/smtp" PORT-smtp starttls PORT-imaps ada FOLDER/pw & JOBS="$JOBS $!"
wait $JOBS
JOBS=""
MOODS=(usual inject full unsure cut silent garbage huge deep)
for mood in "${MOODS[@]}"; do ml_with "mood-$mood" "--mood $mood" "$W/bin/moods" FOLDER $mood & JOBS="$JOBS $!"; done
ml_with mood-strip "--without STARTTLS" "$W/bin/moods" FOLDER strip & JOBS="$JOBS $!"
ml_with postman "" "$W/bin/postman" FOLDER & JOBS="$JOBS $!"
ml_with window "" "$W/bin/window" FOLDER "$W/bin/keys" & JOBS="$JOBS $!"
ml_with sealing "" "$W/bin/sealing" FOLDER "$W/bin/keys" & JOBS="$JOBS $!"
ml_with hand "" "$W/bin/hand" FOLDER & JOBS="$JOBS $!"
ml_with postman-less "--without CONDSTORE,MOVE,LITERAL+,KEYWORDS" "$W/bin/postman" FOLDER & JOBS="$JOBS $!"
wait $JOBS

assert_eq "mails that Python wrote are read" "500 mails, 0 differences" "$(cat "$W/compare.out")"
assert_eq "Python reads the mails that are written" "500 mails, 0 not as they should be" "$(cat "$W/written.out")"
assert_eq "words are found in the mails on this computer, and rules fit" "60 right, 0 wrong" "$(cat "$W/seek.out")"
assert_eq "IMAP" "41 right, 0 wrong" "$(cat "$W/imap-tls.out")"
assert_eq "IMAP that begins without TLS" "41 right, 0 wrong" "$(cat "$W/imap-start.out")"
assert_eq "IMAP with a server that can do nothing besides" "39 right, 0 wrong" "$(cat "$W/imap-less.out")"
assert_eq "IMAP with one that cannot remove single mails" "41 right, 0 wrong" "$(cat "$W/imap-uid.out")"
assert_eq "SMTP" "21 right, 0 wrong" "$(cat "$W/smtp-tls.out")"
assert_eq "SMTP that begins without TLS, and the older way to log in" "21 right, 0 wrong" "$(cat "$W/smtp-start.out")"
for mood in "${MOODS[@]}" strip; do assert_eq "a server that is not as it should be: $mood" "$mood: right" "$(cat "$W/mood-$mood.out")"; done
assert_eq "the postman fetches, sends, and does without a network" "60 right, 0 wrong" "$(cat "$W/postman.out")"
assert_eq "somebody at the window" "145 right, 0 wrong" "$(cat "$W/window.out")"
assert_eq "mails of other programs, and the command mail" "27 right, 0 wrong" "$(cat "$W/hand.out")"
assert_contains "certificates and ciphers of S/MIME, both ways with openssl" "right, 0 wrong" "$(cat "$W/smime.out")"
if [ "$KINDS" = smime ]; then echo "  - OpenPGP against GnuPG is skipped (gpg is not installed)"; else
    assert_contains "keys and ciphers of OpenPGP, both ways with GnuPG" "right, 0 wrong" "$(cat "$W/pgp.out")"
fi
assert_eq "the samples of RFC 9580" "8 right, 0 wrong" "$("$W/bin/samples" tests/mail/rfc9580 2>&1)"
assert_contains "signed and encrypted mails, and 400 damaged ones" "right, 0 wrong" "$(cat "$W/sealed.out")"
assert_eq "somebody signs and encrypts" "120 right, 0 wrong" "$(cat "$W/sealing.out")"
assert_eq "the same with a server that can do less" "60 right, 0 wrong" "$(cat "$W/postman-less.out")"

end_suite
