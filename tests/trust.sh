#!/bin/bash
# Certificates and keys for TLS in std/tls: trust.omg, identity.omg and what is under them.
#
# tests/trust/README.md says what each program there asks. The certificates that are made to
# be hard, those that were revoked, and more names go through the same code in tests/browser.sh, and
# tests/conformance/tls_trust.omg has a few on every back end.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

TR_W="$TMPDIR_TEST/trust"
mkdir -p "$TR_W"/{x64,vm,js,c,keys}

section "Certificates and keys (std/tls)"

# tr_right <what> <what the program printed>
tr_right() {
    local last
    last=$(printf '%s\n' "$2" | tr -d '\r' | tail -n 1)
    if [[ "$last" =~ ^PASS\ .*:\ ([0-9]+)/([0-9]+)\ checks\ passed$ ]]; then
        pass "$1: ${BASH_REMATCH[1]} checks"
    else
        fail "$1" "$(printf '%s\n' "$2" | tr -d '\r' | tail -n 15 | cut -c1-400)"
    fi
}
TR_TEST=tests/trust/certificates_test.omg
tr_right "files, texts, names, and identities that are replaced" "$("$OMG_NATIVE" "$TR_TEST" "$TR_W/x64" 2>&1)"
tr_right "... on the VM" "$("$OMG_NATIVE" --vm "$TR_TEST" "$TR_W/vm" 2>&1)"
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$TR_TEST" "$TR_W/test.js" > "$TR_W/js.log" 2>&1
    tr_right "... in JavaScript" "$(node "$TR_W/test.js" "$TR_W/js" 2>&1)"
fi
if [ -n "$(omg_c_compiler)" ] && [ -z "$OMG_WINDOWS" ]; then
    { "$OMG_NATIVE" --emit-c "$TR_TEST" "$TR_W/test.c" &&
        "$(omg_c_compiler)" -O0 -w "$TR_W/test.c" -o "$TR_W/test-c" -lm -ldl; } > "$TR_W/c.log" 2>&1
    tr_right "... through C" "$("$TR_W/test-c" "$TR_W/c" 2>&1)"
fi

# Made by chains.go, which also knows what Go says about them.
assert_eq "187 chains with everything that can be wrong" "$(tr -d '\r' < tests/trust/chains.expected)" \
    "$("$OMG_NATIVE" tests/trust/judge.omg tests/trust/chains.txt 2>&1 | tr -d '\r')"
assert_eq "... and Go says the same of all but 8, for the reasons in tests/trust/README.md" "8 differ" \
    "$("$OMG_NATIVE" tests/trust/judge.omg tests/trust/chains.txt go 2>&1 | tr -d '\r' | tail -n 1)"

"$OMG_NATIVE" tests/trust/damage.omg tests/browser 300 > "$TR_W/damage.txt" 2>&1
assert_eq "certificates and answers that were damaged are refused, each at once" "3 kinds, 0 wrong" \
    "$(grep -c '^[a-z ,'"'"']*: [0-9]*$' "$TR_W/damage.txt") kinds, $(grep -vc '^[a-z ,'"'"']*: [0-9]*$' "$TR_W/damage.txt") wrong"

# `openssl` on macOS is LibreSSL, which knows other options.
if [ -z "$OMG_WINDOWS" ] && openssl version 2>/dev/null | grep -q '^OpenSSL [3-9]'; then
    TR_K="$TR_W/keys"
    printf 'a message' > "$TR_K/message"
    # tr_key <name> <options of genpkey>...: a key with a certificate
    tr_key() {
        openssl genpkey "${@:2}" -out "$TR_K/$1.pem" 2>/dev/null
        openssl req -x509 -new -key "$TR_K/$1.pem" -subj "/CN=$1" -addext "subjectAltName=DNS:$1.test" -days 9 -out "$TR_K/$1.crt" 2>/dev/null
    }
    # tr_form <name> <new name> <command that writes the key in another form>...
    tr_form() {
        "${@:3}" -in "$TR_K/$1.pem" -out "$TR_K/$2.pem" 2>/dev/null
        cp "$TR_K/$1.crt" "$TR_K/$2.crt"
    }
    tr_key rsa -algorithm RSA -pkeyopt rsa_keygen_bits:2048
    tr_key rsa3 -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -pkeyopt rsa_keygen_pubexp:3
    tr_key pss -algorithm RSA-PSS -pkeyopt rsa_keygen_bits:2048
    tr_key pss384 -algorithm RSA-PSS -pkeyopt rsa_keygen_bits:2048 -pkeyopt rsa_pss_keygen_md:sha384 \
        -pkeyopt rsa_pss_keygen_mgf1_md:sha384 -pkeyopt rsa_pss_keygen_saltlen:48
    tr_key ed25519 -algorithm ED25519
    for tr_c in 256 384 521; do
        tr_key "p$tr_c" -algorithm EC -pkeyopt "ec_paramgen_curve:P-$tr_c"
        tr_form "p$tr_c" "p$tr_c-alone" openssl ec -no_public
        for tr_a in 128 192 256; do
            tr_form "p$tr_c" "p$tr_c-locked$tr_a" openssl pkcs8 -topk8 -v2 "aes-$tr_a-cbc" -v2prf "hmacWithSHA$tr_c" -passout "pass:geheim ä"
            [ "$tr_c" != 521 ] || tr_form "p$tr_c" "p$tr_c-locked$tr_a" openssl pkcs8 -topk8 -v2 "aes-$tr_a-cbc" -v2prf hmacWithSHA1 -passout "pass:geheim ä"
        done
    done
    tr_form rsa rsa-old openssl rsa -traditional
    tr_form rsa rsa-locked openssl pkcs8 -topk8 -v2 aes256 -passout "pass:geheim ä"
    "$OMG_NATIVE" tests/trust/keys.omg "$TR_K" "geheim ä" > "$TR_W/keys.txt" 2>&1
    assert_eq "keys of openssl: 22 are read, and sign in 44 ways that their certificates know" "22 keys, 44 ways, 0 unlike that" \
        "$(cut -d' ' -f1 "$TR_W/keys.txt" | sort -u | wc -l | tr -d ' ') keys, $(wc -l < "$TR_W/keys.txt" | tr -d ' ') ways, $(grep -vc ' true true$\| \(1025\|1281\|1537\) true false$' "$TR_W/keys.txt") unlike that"
    # tr_verify <name> <number of the way>: does openssl say yes to the signature?
    tr_verify() {
        openssl x509 -in "$TR_K/$1.crt" -noout -pubkey > "$TR_K/public"
        local sha=512
        case $2 in
            2055)
                openssl pkeyutl -verify -pubin -inkey "$TR_K/public" -rawin -in "$TR_K/message" -sigfile "$TR_K/$1.$2.sig"
                return
                ;;
            1025 | 1027 | 2052 | 2057) sha=256 ;;
            1281 | 1283 | 2053 | 2058) sha=384 ;;
        esac
        local pss=()
        [ "$2" -lt 2052 ] || pss=(-sigopt rsa_padding_mode:pss -sigopt rsa_pss_saltlen:digest)
        openssl dgst "-sha$sha" -verify "$TR_K/public" ${pss[@]+"${pss[@]}"} -signature "$TR_K/$1.$2.sig" "$TR_K/message"
    }
    assert_eq "... and openssl says yes to each signature" 44 \
        "$(while read -r tr_n _ tr_way _; do tr_verify "$tr_n" "$tr_way" 2>&1; done < "$TR_W/keys.txt" | grep -c 'Verified OK\|Signature Verified Successfully')"
    "$OMG_NATIVE" tests/trust/damage.omg tests/browser 0 "$TR_K"/{p256,p521-alone,ed25519,rsa}.pem > "$TR_W/damage.txt" 2>&1
    assert_eq "damaged keys are refused, or sign as before" "" "$(grep -v '^[a-z ,'"'"']*: [0-9]*$' "$TR_W/damage.txt")"

    # a certificate for development, as openssl sees it
    cat > "$TR_W/made.omg" <<'OMG'
import "std/files" as files
import "std/tls/identity" as identity
alloc made := identity.self_signed(["localhost", "127.0.0.1"])
files.save(args[1] + "/made.crt", made.cert)
files.save(args[1] + "/made.key", made.key)
emit made.fingerprint
OMG
    tr_made=$("$OMG_NATIVE" "$TR_W/made.omg" "$TR_W" 2>&1)
    assert_eq "a certificate made at once: openssl believes it when told to, for its names" "$TR_W/made.crt: OK
$TR_W/made.crt: OK
Key is valid" "$(for tr_n in "-verify_hostname localhost" "-verify_ip 127.0.0.1"; do
        openssl verify -x509_strict -purpose sslserver -CAfile "$TR_W/made.crt" $tr_n "$TR_W/made.crt" 2>&1
    done; openssl pkey -in "$TR_W/made.key" -noout -check 2>&1)"
    assert_eq "... with the fingerprint that openssl counts" "$tr_made" \
        "$(openssl x509 -in "$TR_W/made.crt" -noout -fingerprint -sha256 | sed 's/.*=//' | tr -d ':' | tr 'A-F' 'a-f')"
fi
