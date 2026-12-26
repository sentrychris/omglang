#!/bin/bash
# The web browser in tools/browser.
#
# tests/browser/check.omg asks each part one question and prints the
# answer; the answers are compared with ones that were worked out
# somewhere else: the hashes, ciphers and public-key sums with Python's
# hashlib and the "cryptography" package, the PNG and GIF pictures with
# Pillow, the certificates with openssl (tests/browser/README.md says
# how each file was made). The handshakes are held with `openssl
# s_server` where there is an openssl, and plain HTTP with
# tests/browser/server.omg, which answers awkwardly on purpose. The
# JavaScript engine is compared with Node, and pages with scripts with
# Chromium: what each printed is kept in tests/browser/js/want and
# tests/browser/want/js-*.txt.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

BR_W="$TMPDIR_TEST/browser"
BR_PORT=19971
BR_TLS_PORT=19972
mkdir -p "$BR_W"

br() { "$BR_W/check" "$@" 2>&1 | tr -d '\r'; }

# The six programs of this suite are built at the same time, the largest
# first. Where omg builds through a C compiler (macOS) each of them keeps
# a processor busy for up to a minute. `br_built NAME` waits for one.
br_build() {
    "$OMG_NATIVE" --build "$2" "$BR_W/$1" >/dev/null 2>&1 &
    eval "BR_BUILD_$1=$!"
}
br_built() {
    local pid="BR_BUILD_$1"
    wait "${!pid}"
}
br_build browser tools/browser/browser.omg
br_build check tests/browser/check.omg
br_build js tools/browser/js/run.omg
br_build wycheproof tests/browser/wycheproof.omg
br_build server tests/browser/server.omg
br_build pour tests/browser/pour.omg

section "Browser: its parts (tools/browser)"

br_built check
if is_executable "$BR_W/check"; then
    pass "the checker builds"
else
    fail "the checker builds"
fi

# 116 vectors: SHA-1, SHA-2, HMAC, HKDF, both ciphers (and that a changed
# byte is noticed), X25519 with the two examples of RFC 7748, key
# agreement and ECDSA on P-256, P-384 and P-521, RSA signatures old and PSS.
assert_eq "hashes, ciphers and public-key sums give the reference answers" \
    "hash: 40
hmac: 15
hkdf: 9
aead: 24
x25519: 5
ecdh: 6
ecdsa: 9
rsa: 4
pss: 4
wrong: 0" \
    "$(br crypto tests/browser/vectors.txt)"

# What is right by the sums and refused all the same: RSA keys too big
# or too small, exponents too long or 1, and signatures that are not
# exactly as long as the key.
assert_eq "RSA keys of absurd sizes and signatures of the wrong length are refused" "rsa: 3
norsa: 7
wrong: 0" \
    "$(br crypto tests/browser/rsa-edges.txt)"

# 6320 questions of Project Wycheproof, made to catch the mistakes that
# code like this is known to make. A run takes about a minute of one
# processor, so four files are done at a time.
br_built wycheproof
assert_eq "the Wycheproof vectors: ciphers, key agreement, signatures" \
"aes_gcm_test: 133, wrong: 0
chacha20_poly1305_test: 316, wrong: 0
ecdh_secp256r1_ecpoint_test: 355, wrong: 0
ecdh_secp384r1_ecpoint_test: 790, wrong: 0
ecdh_secp521r1_ecpoint_test: 661, wrong: 0
ecdsa_secp256r1_sha256_test: 484, wrong: 0
ecdsa_secp256r1_sha512_test: 554, wrong: 0
ecdsa_secp384r1_sha384_test: 504, wrong: 0
ecdsa_secp521r1_sha512_test: 542, wrong: 0
hkdf_sha256_test: 86, wrong: 0
hkdf_sha384_test: 83, wrong: 0
hmac_sha256_test: 174, wrong: 0
hmac_sha384_test: 174, wrong: 0
rsa_pss_2048_sha256_mgf1_32_test: 108, wrong: 0
rsa_pss_2048_sha384_mgf1_48_test: 141, wrong: 0
rsa_pss_4096_sha512_mgf1_64_test: 179, wrong: 0
rsa_signature_2048_sha256_test: 259, wrong: 0
rsa_signature_3072_sha384_test: 259, wrong: 0
x25519_test: 518, wrong: 0" \
    "$(ls tests/browser/wycheproof/*.txt | xargs -P 4 -n 1 "$BR_W/wycheproof" run 2>&1 | tr -d '\r' | LC_ALL=C sort)"

# Certificates: a root (RSA), an issuer under it (P-384) and a server
# certificate under that (P-256), all good for a hundred years. The
# time is given, so the answers do not change as the years pass.
BR_PKI=tests/browser/pki
BR_NOW=1800000000
assert_eq "a chain that leads to a trusted root is good" "good" \
    "$(br cert $BR_PKI/chain.pem site.test $BR_NOW $BR_PKI/root.pem)"
assert_eq "a * in a certificate stands for one label" "good" \
    "$(br cert $BR_PKI/chain.pem a.wild.test $BR_NOW $BR_PKI/root.pem)"
assert_eq "... and for one only" "its certificate is for site.test, not for a.b.wild.test" \
    "$(br cert $BR_PKI/chain.pem a.b.wild.test $BR_NOW $BR_PKI/root.pem)"
assert_eq "a certificate can name an address" "good" \
    "$(br cert $BR_PKI/chain.pem 127.0.0.1 $BR_NOW $BR_PKI/root.pem)"
assert_eq "a certificate for another name is refused" "its certificate is for site.test, not for other.test" \
    "$(br cert $BR_PKI/chain.pem other.test $BR_NOW $BR_PKI/root.pem)"
assert_eq "a root nobody vouched for is refused" \
    "its certificate was issued by OMG Test Issuer, which this browser does not know" \
    "$(br cert $BR_PKI/chain.pem site.test $BR_NOW)"
assert_contains "a certificate from the future is refused" "is not valid before" \
    "$(br cert $BR_PKI/chain.pem site.test 1000000000 $BR_PKI/root.pem)"
assert_contains "a certificate that ran out is refused" "(site.test) ran out on" \
    "$(br cert $BR_PKI/chain-short.pem site.test 1900000000 $BR_PKI/root.pem)"
assert_eq "a chain with a link missing is refused" \
    "its certificate was issued by OMG Test Issuer, which this browser does not know" \
    "$(br cert $BR_PKI/chain-alone.pem site.test $BR_NOW $BR_PKI/root.pem)"
assert_eq "a certificate with one bit changed is refused" \
    "a signature in its chain of certificates is wrong" \
    "$(br cert $BR_PKI/chain-altered.pem site.test $BR_NOW $BR_PKI/root.pem)"
assert_eq "a certificate signed by one that may not sign is refused" \
    "a certificate in its chain (site.test) is not allowed to sign others" \
    "$(br cert $BR_PKI/chain-below.pem below.test $BR_NOW $BR_PKI/root.pem)"
assert_eq "a chain whose authorities have P-521 keys is good" "good" \
    "$(br cert $BR_PKI/chain-p521.pem curve.test $BR_NOW $BR_PKI/root-p521.pem)"
assert_eq "a certificate signed with RSA-PSS is good" "good" \
    "$(br cert $BR_PKI/rsa.pem rsa.test $BR_NOW $BR_PKI/root.pem)"
# Seven authorities with one name and one key, so that each vouches for
# all the others: 13,699 chains to try, minutes of sums.
assert_eq "a maze of certificates is given up on" \
    "there are too many ways through its chain of certificates" \
    "$(br cert $BR_PKI/chain-maze.pem maze.test $BR_NOW $BR_PKI/root.pem)"
assert_eq "a self-signed certificate is refused" \
    "its certificate was issued by site.test, which this browser does not know" \
    "$(br cert $BR_PKI/lone.pem site.test $BR_NOW $BR_PKI/root.pem)"
assert_eq "... unless it is itself on the list" "good" \
    "$(br cert $BR_PKI/lone.pem site.test $BR_NOW $BR_PKI/lone.pem)"

# The list that comes with the browser: a key that it cannot use would
# lock out every site below that authority.
assert_eq "every authority on the browser's own list has a key it can use" "rsa: 79
p256: 3
p384: 35
p521: 1
with a key of another kind: 0
own signature right: 115, wrong: 0, too old to look at: 3" \
    "$(br authorities)"

# A second authority, for what a certificate may not do. openssl verify
# refuses the same five chains.
assert_eq "a device's own certificate on the list is good for the device" "good" \
    "$(br cert $BR_PKI/trust-device.pem device.test $BR_NOW $BR_PKI/trust.pem)"
assert_eq "... and does not vouch for a bank" \
    "a certificate in its chain (device.test) is not allowed to sign others" \
    "$(br cert $BR_PKI/chain-by-device.pem bank.test $BR_NOW $BR_PKI/trust.pem)"
assert_eq "a trusted authority's own limit on the length of the chain is kept" \
    "its chain of certificates is longer than its issuer allows" \
    "$(br cert $BR_PKI/chain-past-limit.pem bank.test $BR_NOW $BR_PKI/trust.pem)"
assert_eq "an issuer limited to other names is refused" \
    "its issuer (OMG Named Issuer) may not vouch for a server of that name" \
    "$(br cert $BR_PKI/chain-named.pem bank.test $BR_NOW $BR_PKI/trust.pem)"
assert_eq "an issuer of certificates for mail does not vouch for a server" \
    "a certificate in its chain (OMG Mail Issuer) is not allowed to sign others" \
    "$(br cert $BR_PKI/chain-mail.pem bank.test $BR_NOW $BR_PKI/trust.pem)"
assert_eq "a certificate with a condition nobody knows is refused" \
    "its certificate sets a condition this browser does not know" \
    "$(br cert $BR_PKI/chain-odd.pem bank.test $BR_NOW $BR_PKI/trust.pem)"
assert_eq "a chain found good is looked at again once a certificate in it ran out" "good
its certificate (OMG Brief Issuer) ran out on 24 January 2027" \
    "$(br cert $BR_PKI/chain-brief.pem bank.test $BR_NOW,1900000000 $BR_PKI/trust.pem)"
assert_eq "27 chains that keep a rule or break one, limits to names above all" \
    "$(tr -d '\r' < tests/browser/want/chains.txt)" "$(br chains tests/browser/chains.txt)"
assert_eq "a name is the same in every kind of text that certificates use" "wrong: 0" \
    "$(br names tests/browser/names.txt | tail -n 1)"
assert_eq "170 chains that are hard to judge (tests/browser/hard)" \
    "$(tr -d '\r' < tests/browser/want/hard.txt)" "$(br hard tests/browser/hard/chains.txt)"

# Lists of revoked certificates and answers about them, on one day in
# January 2027.
assert_eq "91 cases of revoked certificates, and of lists and answers that are worth nothing" \
    "$(tr -d '\r' < tests/browser/want/revoked.txt)" "$(br revoked tests/browser/revoked.txt)"

assert_eq "addresses are taken apart and links resolved" \
    "$(tr -d '\r' < tests/browser/want/urls.txt)" "$(br url tests/browser/urls.txt)"
assert_eq "who owns a name, what a site hears about another, what a page may have" "191 rules, 0 wrong" \
    "$(br rules tests/browser/rules.txt)"
assert_eq "from where a page may have pictures whose rules name some sources, as in Chromium" "198 questions, 0 wrong" \
    "$(br sources tests/browser/sources.txt)"
assert_eq "151 made-up series of visits leave the cookies that they leave in Chromium" "151 stories, 0 wrong" \
    "$(br cookies tests/browser/cookies.txt)"
assert_eq "which servers are only asked over HTTPS (RFC 6797)" "49 questions, 0 wrong" \
    "$(br https tests/browser/https.txt)"
assert_eq "the HTML parser builds the expected tree" \
    "$(tr -d '\r' < tests/browser/want/dom.txt)" "$(br dom tests/browser/pages/dom.html)"
assert_eq "a gzip file unpacks to what was packed" \
    "14740 cd6584ac61db682c9ff7e4e8a0cb9db59aa6015c9b924caef45b7f770628d936" \
    "$(br gunzip tests/browser/pages/twenty.gz)"

# These are Pillow's pixels, for JPEG too: tools/draw/jpeg.omg rounds as
# libjpeg does.
while read -r br_name br_want; do
    [ -z "$br_name" ] && continue
    assert_eq "picture $br_name decodes to the expected pixels" "44x30 $br_want" \
        "$(br image tests/browser/pages/$br_name)"
done <<'EOF'
rgb.png 8487c7c62d42b3f8b4e0387d4adb1b43df3a57c10da26e61089e0b95e92f491f
rgba.png 5f1bddfb75910a8cddc2525ab76927785261c348e08bf42542e349e0ea35864c
palette.png 5c4144e7dd69fc685a475a85a4ba276eb5e9da2b6da2f0de76d8fe846bdeb43f
gray.png ca3b073eab02fb43e969c8e0b29004185082fff7dd470bfb4b791cbd4a2f87c4
plain.gif 6773c563c0daf7af7b8eb6f74a03094d9d246aebb55c7efaccf35f0d250d64cb
see-through.gif b509e7948256cfe3cf6b01c52b3a5eaa71d115bad4a61f9169288c4859932f71
baseline.jpg dae74e8bdd0b0f5ea08fe3aca40b829385f682c14be834e0cae420b50d955b70
progressive.jpg 01567d35410d79ca3cca0e0a6e14a90973fbb47f1711783df1965321b8a326e3
gray.jpg 18762f2575cfba6f8658099b7814f02d60a3d9429d3ccfba175b33b37a62a11c
EOF

# === Layout and painting =====================================================
section "Browser: layout and painting"

br_built browser
if is_executable "$BR_W/browser"; then
    pass "the browser builds"
else
    fail "the browser builds"
fi

# The pages used here hold no text, so that nothing depends on which
# fonts a machine has. Still the layout asks for a font to know how
# tall a line is; the ones in tools/draw/fonts will do.
if [ "$(br fonts)" = "found" ]; then
    # collapsing margins, floats and clear, absolute positions, auto
    # margins, flex rows and columns, a grid with fr tracks and a
    # spanning item, a table, inline blocks, min/max, border-box
    assert_eq "boxes go where CSS says (800 wide)" \
        "$(tr -d '\r' < tests/browser/want/boxes.txt)" "$(br boxes tests/browser/pages/boxes.html 800)"
    assert_contains "percentages follow the width of the page" "block div#fr 276,94 114x40" \
        "$(br boxes tests/browser/pages/boxes.html 400)"

    "$BR_W/browser" tests/browser/pages/paint.html --page-only --size 240x190 \
        --screenshot "$BR_W/paint.png" >/dev/null 2>&1
    assert_eq "a page is painted to the same pixels everywhere" \
        "5ce9cd6aea8076ae2001b2177f5168ecfc8cd8617c715504f7e67f76c3fb4abb" "$(br sum "$BR_W/paint.png")"

    # The page with text: with the fonts that come with OMG and no others.
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/pages/text.html --page-only --size 330x300 \
        --screenshot "$BR_W/text.png" >/dev/null 2>&1
    assert_eq "... and so is one with text, in our own fonts" \
        "91c32c7c68b9226ff628ffa2326242c842679bb2268f8ea0d0911ad00a8cabf4" "$(br sum "$BR_W/text.png")"

    assert_eq "selected text stays where it is, in colours of high contrast" \
        "letters, 0 points of them gone, 0 where there were none" "$(OMG_FONTS=tools/draw/fonts br marked tests/browser/pages/marked.html 500)"

    # Text that runs from right to left, or both ways.
    assert_eq "letters stand where Chromium puts them, in text of both directions" \
        "$(tr -d '\r' < tests/browser/want/ways.txt)" "$(br ways tests/browser/ways.txt tests/browser)"
    assert_eq "... and so they do three times as large" \
        "$(tr -d '\r' < tests/browser/want/ways.txt)" "$(br ways tests/browser/ways.txt tests/browser 3)"
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/pages/ways.html --page-only --size 420x700 \
        --screenshot "$BR_W/ways.png" >/dev/null 2>&1
    assert_eq "Hebrew, Arabic and Thai are painted to the same pixels everywhere" \
        "54580f32e86177b13e6d575593fd9fbba7c3ee88f692d93c58be8be9aba28453" "$(br sum "$BR_W/ways.png")"
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/pages/scripts.html --page-only --size 480x640 \
        --screenshot "$BR_W/scripts.png" >/dev/null 2>&1
    assert_eq "... and so are Hindi, Khmer, Burmese and others" \
        "c49cb06579a3eec671f7f02eaa3c7fc2832ebf8d778c383081f72a84d8b74a01" "$(br sum "$BR_W/scripts.png")"

    "$BR_W/browser" tests/browser/pages/dom.html --screenshot "$BR_W/dom.png" >/dev/null 2>&1
    assert_eq "a page with text is drawn (the window as a PNG file)" "89504e47" \
        "$(head -c 4 "$BR_W/dom.png" 2>/dev/null | od -An -tx1 | tr -d ' \n')"
    assert_exit_code "a page that is not there gives an error page, not a crash" 0 \
        "$BR_W/browser" "$BR_W/no-such-page.html" --screenshot "$BR_W/none.png"
else
    echo "  (no TrueType font found on this machine: layout and painting not tested)"
fi
assert_exit_code "an unknown option is refused" 2 "$BR_W/browser" --no-such-option

# === HTTP ====================================================================
section "Browser: HTTP"

br_built server
"$BR_W/server" $BR_PORT > "$BR_W/server.log" 2>&1 &
BR_PID=$!
br_tries=0
while [ $br_tries -lt 50 ]; do
    [ "$(curl -s -m 2 "http://127.0.0.1:$BR_PORT/ready" 2>/dev/null)" != "" ] && break
    sleep 0.2
    br_tries=$((br_tries + 1))
done
BR_AT="http://127.0.0.1:$BR_PORT"

assert_contains "a page is fetched" "200 text/html $BR_AT/hello
<p>hello" "$(br fetch $BR_AT/hello)"
assert_eq "a body sent in chunks is put together" "200 text/plain $BR_AT/chunked
in three parts" "$(br fetch $BR_AT/chunked)"
assert_eq "a gzipped body is unpacked" "200 text/plain $BR_AT/gzip
squeezed, then sent" "$(br fetch $BR_AT/gzip)"
assert_eq "a redirect is followed, and the address is the new one" "200 text/plain $BR_AT/landed?from=redirect
GET /landed?from=redirect [] " "$(br fetch $BR_AT/redirect)"
assert_eq "a redirect that never ends is given up" \
    "failed: the site keeps sending the browser somewhere else" "$(br fetch $BR_AT/loop)"
assert_eq "cookies come back, but only where their path says" "200 text/plain $BR_AT/show
cookies: taste=ginger" "$(br fetch $BR_AT/cookie)"
assert_eq "a body that ends when the connection does is read whole" "200 text/plain $BR_AT/until-close
all there is" "$(br fetch $BR_AT/until-close)"
assert_eq "an error status still has a body" "404 text/plain $BR_AT/missing
nothing here" "$(br fetch $BR_AT/missing)"
assert_contains "a server that is not there is reported" "failed: could not connect" \
    "$(br fetch http://127.0.0.1:19970/)"

# === JavaScript ==============================================================
section "Browser: JavaScript"

# The engine alone first: each script of tests/browser/js prints
# lines, and want/ holds what Node prints for the same script
# (differences.js is the exception: it holds what this engine does
# differently, on purpose or not yet, and its answers are its own).
br_built js
if is_executable "$BR_W/js"; then
    pass "the JavaScript engine builds"
else
    fail "the JavaScript engine builds"
fi
# A string of a program built through C ends at its first NUL
# character (omg_rt.h keeps strings the way C does), so there the
# engine cannot hold "\0" either. char-zero.js is everything that needs
# one, and is run only where omg writes machine code itself.
br_scripts=""
for br_js in tests/browser/js/*.js; do
    case "$(omg_default_target):$br_js" in
        c:*/char-zero.js) echo "  (built through C: char-zero.js not run, see docs/06-runtime.md)" ;;
        *) br_scripts="$br_scripts $br_js" ;;
    esac
done
for br_js in $br_scripts; do
    br_name=$(basename "$br_js" .js)
    assert_eq "script $br_name.js prints what it should" \
        "$(tr -d '\r' < "tests/browser/js/want/$br_name.txt")" \
        "$("$BR_W/js" "$br_js" 2>&1 | tr -d '\r')"
done
# The same again with the collector running whenever it may (after
# each script and each timer) instead of when enough garbage has
# gathered: freeing something that is still in use would show.
br_bad=""
for br_js in $br_scripts; do
    br_name=$(basename "$br_js" .js)
    if [ "$("$BR_W/js" --collect-always "$br_js" 2>&1 | tr -d '\r')" != "$(tr -d '\r' < "tests/browser/js/want/$br_name.txt")" ]; then
        br_bad="$br_bad $br_name.js"
    fi
done
assert_eq "the scripts print the same while memory is collected at every chance" "" "$br_bad"

# Then pages, whose scripts print with console.log; want/js-*.txt is
# what Chromium prints for the same page. The boxes these pages ask
# the size of hold no text. `br_page ADDRESS`: what the page printed,
# without what the browser itself says about a file it could not get.
br_page() {
    "$BR_W/browser" --console --dump --wait 3000 "$@" 2>&1 | tr -d '\r' |
        sed '/^<html>/,$d' | grep -v '^Could not \(load the script\|fetch\)\|^The rules of this page do not'
}
if [ "$(br fonts)" = "found" ]; then
    assert_eq "scripts read and change the page as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-dom.txt)" "$(br_page tests/browser/pages/js/dom.html)"
    assert_eq "crypto.getRandomValues() fills typed arrays, and nothing around them" \
        "$(tr -d '\r' < tests/browser/want/js-random.txt)" "$(br_page tests/browser/pages/js/random.html)"
    assert_eq "events, forms, timers, styles and sizes as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-events.txt)" "$(br_page tests/browser/pages/js/events.html)"
    assert_eq "which scripts run, and when, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-turns.txt)" "$(br_page tests/browser/pages/js/turns.html)"
    # without a mouse: Tab, Enter, Space and arrows, and :focus in styles
    br_keys="$(tr '\n\r' '  ' < tests/browser/pages/js/keys.txt)"
    assert_eq "Tab goes where it goes in Chromium, and keys do the same there" \
        "$(tr -d '\r' < tests/browser/want/js-keys.txt)" \
        "$(br_page --page-only --size 1000x600 --keys "$br_keys" tests/browser/pages/js/keys.html)"
    assert_eq "text that is found: the keyboard goes on from there" "focus a2
focus a4" "$(br_page --keys "Control+f B O L D Escape" tests/browser/pages/js/keys.html | grep '^focus')
$(br_page --keys "Control+f m a i n Space p a r t Escape Tab" tests/browser/pages/js/keys.html | grep '^focus')"
    assert_eq "scripts and autofocus: who gets the keyboard is who gets it in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-focus.txt)" \
        "$(for br_part in "" "#main" "#plain"; do br_page --page-only --size 1000x600 "$BR_AT/page/focus.html$br_part"; done)"
    assert_eq "a line is as high as the fonts of all its letters want, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-heights.txt)" \
        "$(OMG_FONTS=tools/draw/fonts br_page --page-only --size 700x700 tests/browser/pages/js/heights.html)"
    br_chosen() {
        OMG_FONTS=tools/draw/fonts br_page --page-only --size "$1" --keys "$(tr '\n\r' '  ' < "tests/browser/pages/js/$2.txt")" "tests/browser/pages/js/$2.html"
    }
    assert_eq "what the mouse and the keys select, in a page and in its fields, and what is copied, cut and pasted" \
        "$(tr -d '\r' < tests/browser/want/js-choose.txt)" "$(br_chosen 1000x600 choose)"
    # In two halves: a command line of Windows has room for 32,767 characters.
    br_edges() {
        local br_part
        for br_part in 1,318p 319,636p; do
            OMG_FONTS=tools/draw/fonts br_page --page-only --size 1000x600 \
                --keys "$(sed -n "$br_part" tests/browser/pages/js/edges.txt | tr '\n\r' '  ') Home" tests/browser/pages/js/edges.html
        done | tr '\n' ' ' | tr -s ' '
    }
    assert_eq "the mouse selects as in Chromium in lines that go both ways" \
        "$(tr '\n\r' '  ' < tests/browser/want/js-edges.txt | tr -s ' ')" "$(br_edges)"
    # here Chromium has the empty line behind the paragraph too
    assert_eq "three clicks take a paragraph, four put the caret there again" 'click 3 Select me:0 Select me:58 forward "Select me, please: don'"'"'t stop at 3,141.59 here (or there)."
click 4 Select me:24 Select me:24 none ""' \
        "$(OMG_FONTS=tools/draw/fonts br_page --page-only --size 1000x600 --keys "$(for br_part in 1 2 3 4; do echo "down:300,23 up:300,23"; done | tr '\n' ' ')" tests/browser/pages/js/choose.html | tail -n +3)"
    br_ranges() {
        for br_part in select ranges; do
            OMG_FONTS=tools/draw/fonts br_page --page-only --size 600x700 "$@" "tests/browser/pages/js/$br_part.html"
        done
    }
    assert_eq "scripts select, and ranges stay where they were in a document that changes, as in Chromium" \
        "$(cat tests/browser/want/js-select.txt tests/browser/want/js-ranges.txt | tr -d '\r')" "$(br_ranges)"
    assert_eq "... and when memory is collected at every chance" \
        "$(cat tests/browser/want/js-select.txt tests/browser/want/js-ranges.txt | tr -d '\r')" "$(br_ranges --collect-always)"
    # Chinese, Japanese and Korean (tools/typing): in fields, never in one for
    # a password, and in the bar that looks for text. The list is open when
    # the picture is taken.
    br_writes() {
        echo "-- $1"
        XDG_DATA_HOME="$BR_W/${3:-words}" br_page ${4:-} --write-with "$1" --keys "$2" --size 700x500 --screenshot "$BR_W/compose.png" tests/browser/pages/js/compose.html
    }
    assert_eq "what a page hears of text from an input method" \
        "$(tr -d '\r' < tests/browser/want/js-compose.txt)" \
        "$(br_writes jp-us "Tab Home Right Right n e k o Space Enter , Tab a"
           br_writes cn "Tab Tab Tab Home n i h a o Space w o Escape x i"
           br_writes kr "Control+f g k s r n r d j Escape Tab"
           br_writes de "Tab End Control+. k a t z e Down Enter x")"
    br_writes de "Tab End Control+. k a t z e Down Enter x" private-words --private >/dev/null
    assert_eq "... and what is chosen is remembered, but not from a private window" "signs.txt | " \
        "$(cd "$BR_W/words/omg/typing" && echo *) | $(find "$BR_W/private-words" -type f 2>/dev/null)"
    # pages twice as large in a window twice as large
    assert_eq "scripts measure the same on a page that is enlarged" \
        "$(tr -d '\r' < tests/browser/want/js-dom.txt)
$(tr -d '\r' < tests/browser/want/js-events.txt)" \
        "$(br_page --page-only --size 2176x1436 --zoom 2 tests/browser/pages/js/dom.html)
$(br_page --page-only --size 2176x1436 --zoom 2 tests/browser/pages/js/events.html)"

    # the test server hands the page out, so that its scripts may ask
    # the same server for more
    assert_eq "fetch, XMLHttpRequest, cookies and added scripts as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-net.txt)" "$(br_page "$BR_AT/page/net.html")"
    # the same server as a proxy that plays three sites
    assert_eq "what the scripts of one site get from another, and what the servers hear, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-sites.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/sites.html)"
    assert_eq "going back and loading again: who asked stays the same" \
        "$(tr -d '\r' < tests/browser/want/js-back.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT "http://www.example.com/say/1?h=Content-Type:%20text/html&b=%3Cscript%20src%3D%22/page/back.js%22%3E%3C/script%3E")"
    assert_eq "what a page's own rules (Content-Security-Policy) keep from it, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-csp.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/csp.html)"
    # elements and listeners that scripts hold in every way there is,
    # while timers make and drop thousands of others
    assert_eq "what scripts still hold is there after timers made garbage" \
        "$(tr -d '\r' < tests/browser/want/js-collector.txt)" "$(br_page tests/browser/pages/js/collector.html)"
    assert_eq "... and when memory is collected after every timer" \
        "$(tr -d '\r' < tests/browser/want/js-collector.txt)" \
        "$(br_page --collect-always tests/browser/pages/js/collector.html)"
    assert_eq "the other pages print the same while memory is collected at every chance" \
        "$(tr -d '\r' < tests/browser/want/js-dom.txt)
$(tr -d '\r' < tests/browser/want/js-events.txt)
$(tr -d '\r' < tests/browser/want/js-net.txt)" \
        "$(br_page --collect-always tests/browser/pages/js/dom.html)
$(br_page --collect-always tests/browser/pages/js/events.html)
$(br_page --collect-always "$BR_AT/page/net.html")"
    assert_eq "with --no-js the scripts of a page do not run" "" \
        "$("$BR_W/browser" --no-js --console --dump tests/browser/pages/js/dom.html 2>&1 | tr -d '\r' | sed '/^<html>/,$d')"

    section "Browser: what it remembers"
    source tests/browser/memory.sh

    section "Browser: files that it saves, and windows"
    source tests/browser/saving.sh

    section "Browser: bookmarks"
    source tests/browser/bookmarks.sh
else
    echo "  (no TrueType font found on this machine: pages with scripts not tested)"
fi

curl -s -m 5 "$BR_AT/quit" >/dev/null 2>&1
kill $BR_PID 2>/dev/null
wait $BR_PID 2>/dev/null

# === TLS =====================================================================
section "Browser: TLS"

# Against openssl's test server, with a key made on the spot. Not on
# Windows, where starting and stopping it from here is not dependable.
if [ -z "$OMG_WINDOWS" ] && command -v openssl >/dev/null 2>&1; then
    openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes \
        -keyout "$BR_W/ec.key" -out "$BR_W/ec.pem" -days 2 -subj "/CN=localhost" \
        -addext "subjectAltName=DNS:localhost,IP:127.0.0.1" >/dev/null 2>&1
    openssl req -x509 -newkey rsa:2048 -nodes \
        -keyout "$BR_W/rsa.key" -out "$BR_W/rsa.pem" -days 2 -subj "/CN=localhost" \
        -addext "subjectAltName=DNS:localhost,IP:127.0.0.1" >/dev/null 2>&1

    openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:secp521r1 -nodes \
        -keyout "$BR_W/p521.key" -out "$BR_W/p521.pem" -days 2 -subj "/CN=localhost" \
        -addext "subjectAltName=DNS:localhost,IP:127.0.0.1" >/dev/null 2>&1

    # `br_against CERT COMMAND s_server-options...`: start the server, run
    # the command until it is there, and leave what it printed in BR_GOT.
    br_against() {
        local cert="$1" command="$2"
        shift 2
        openssl s_server -accept $BR_TLS_PORT -cert "$BR_W/$cert.pem" -key "$BR_W/$cert.key" \
            -www -quiet "$@" >/dev/null 2>&1 &
        local pid=$!
        local tries=0
        while [ $tries -lt 25 ]; do
            BR_GOT=$($command)
            case "$BR_GOT" in *"could not connect"*) sleep 0.2 ;; *) break ;; esac
            tries=$((tries + 1))
        done
        kill $pid 2>/dev/null
        wait $pid 2>/dev/null
        BR_TLS_PORT=$((BR_TLS_PORT + 1))
    }

    # `br_tls NAME WANT CERT s_server-options...`: fetch a page, and
    # compare the two lines that say how.
    br_fetch() { br fetch "https://127.0.0.1:$BR_TLS_PORT/" "$BR_W/$br_cert.pem" | head -n 2; }
    br_tls() {
        local name="$1" want="$2"
        br_cert="$3"
        shift 3
        br_against "$br_cert" br_fetch "$@"
        assert_eq "$name" "$want" "$BR_GOT"
    }
    br_ok() { printf '200 text/html https://127.0.0.1:%s/\n%s' "$BR_TLS_PORT" "$1"; }

    br_tls "TLS 1.3 with ChaCha20-Poly1305 and X25519" "$(br_ok "TLS 1.3, ChaCha20-Poly1305")" ec -tls1_3
    br_tls "TLS 1.3 with AES-128-GCM, an RSA certificate" "$(br_ok "TLS 1.3, AES-128-GCM")" rsa \
        -tls1_3 -ciphersuites TLS_AES_128_GCM_SHA256
    br_tls "TLS 1.3 with AES-256-GCM, after being asked for a P-384 key" "$(br_ok "TLS 1.3, AES-256-GCM")" ec \
        -tls1_3 -ciphersuites TLS_AES_256_GCM_SHA384 -groups P-384
    br_tls "TLS 1.3 after being asked for a P-256 key" "$(br_ok "TLS 1.3, ChaCha20-Poly1305")" rsa \
        -tls1_3 -groups P-256
    br_tls "TLS 1.2 with ECDSA and AES-128-GCM" "$(br_ok "TLS 1.2, AES-128-GCM")" ec \
        -tls1_2 -cipher ECDHE-ECDSA-AES128-GCM-SHA256
    br_tls "TLS 1.2 with RSA and AES-256-GCM" "$(br_ok "TLS 1.2, AES-256-GCM")" rsa \
        -tls1_2 -cipher ECDHE-RSA-AES256-GCM-SHA384
    br_tls "TLS 1.2 with ChaCha20-Poly1305 on P-384" "$(br_ok "TLS 1.2, ChaCha20-Poly1305")" rsa \
        -tls1_2 -cipher ECDHE-RSA-CHACHA20-POLY1305 -curves P-384
    br_tls "TLS 1.3 with a P-521 certificate, after being asked for a P-521 key" \
        "$(br_ok "TLS 1.3, ChaCha20-Poly1305")" p521 -tls1_3 -groups P-521
    br_tls "TLS 1.2 with a P-521 certificate and keys on P-521" "$(br_ok "TLS 1.2, AES-256-GCM")" p521 \
        -tls1_2 -cipher ECDHE-ECDSA-AES256-GCM-SHA384 -curves P-521
    br_tls "a server that asks for a client certificate gets none, politely" \
        "$(br_ok "TLS 1.3, ChaCha20-Poly1305")" ec -tls1_3 -verify 1
    br_tls "a server with only RSA key exchange is refused" \
        "failed: the secure connection to 127.0.0.1 failed: the server refused: no cipher or version in common" rsa \
        -tls1_2 -cipher AES128-GCM-SHA256
    br_tls "a server with only TLS 1.1 is refused" \
        "failed: the secure connection to 127.0.0.1 failed: the server refused: no TLS version in common" rsa \
        -tls1_1 -cipher DEFAULT@SECLEVEL=0

    # A server says that it is only to be asked over HTTPS, also in the next
    # run. The server of the other tests stands in between, as a proxy: names
    # on this machine are left out of this.
    openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes \
        -keyout "$BR_W/bank.key" -out "$BR_W/bank.pem" -days 2 -subj "/CN=bank.test" \
        -addext "subjectAltName=DNS:bank.test,DNS:www.bank.test" >/dev/null 2>&1
    printf 'HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nStrict-Transport-Security: max-age=1000\r\nConnection: close\r\n\r\nsafe' > "$BR_W/account"
    (cd "$BR_W" && exec openssl s_server -accept $BR_TLS_PORT -cert bank.pem -key bank.key -HTTP -quiet >/dev/null 2>&1) &
    br_pid=$!
    "$BR_W/server" $BR_PORT "$BR_W" $BR_TLS_PORT &
    br_proxy=$!
    sleep 0.5
    br_bank() {
        "$BR_W/browser" --dump --wait 200 --proxy 127.0.0.1:$BR_PORT --ca-file "$BR_W/bank.pem" --profile "$BR_W/bank" "$1/account" 2>&1 |
            sed -E 's/<[^>]*>//g; s/.*GET.*/in the open/'
    }
    assert_eq "a server that wants to be asked over HTTPS only is, in the next run too" "in the open
safe
safe
in the open" "$(br_bank http://bank.test; br_bank https://bank.test; br_bank http://bank.test; br_bank http://www.bank.test)"
    # a page there leads to files, one of them in the open
    curl -s --raw -i "http://127.0.0.1:$BR_PORT/gzip?application/gzip" > "$BR_W/packed-there"
    for br_c in https://bank.test/packed-there "http://other.test/gzip?application/gzip" "http://other.test/say/1?s=302&h=Location:%20https://bank.test/packed-there"; do
        printf 'HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nConnection: close\r\n\r\n<script>location.href = "%s"</script>' "$br_c" > "$BR_W/leads"
        "$BR_W/browser" --dump --wait 200 --proxy 127.0.0.1:$BR_PORT --ca-file "$BR_W/bank.pem" --downloads "$BR_W/safe" https://bank.test/leads 2>&1 |
            sed -n 's/.*is not saved/not saved/p' >> "$BR_W/leads.txt"
    done
    assert_eq "files come over HTTPS, and to a page from there in no other way" "not saved: the page came over HTTPS, and this would not
not saved: the page came over HTTPS, and this would not
packed" "$(cat "$BR_W/leads.txt"; ls "$BR_W/safe")"
    kill $br_pid $br_proxy 2>/dev/null
    wait $br_pid $br_proxy 2>/dev/null
    BR_TLS_PORT=$((BR_TLS_PORT + 1))

    # Two files whose length nobody says. One server says goodbye at the end,
    # the line to the other is cut.
    for br_c in whole cut; do
        openssl s_server -accept $BR_TLS_PORT -cert "$BR_W/ec.pem" -key "$BR_W/ec.key" -quiet -naccept 1 >/dev/null 2>&1 \
            < <(printf 'HTTP/1.1 200 OK\r\nContent-Type: application/x-foo\r\n\r\nall of it'; sleep $([ $br_c = cut ] && echo 3 || echo 1)) &
        br_pid=$!
        sleep 0.4
        "$BR_W/browser" --dump --wait 100 --ca-file "$BR_W/ec.pem" --downloads "$BR_W/ended" "https://127.0.0.1:$BR_TLS_PORT/$br_c" 2>&1 | sed -n 's/^browser: //p' &
        br_job=$!
        [ $br_c = cut ] && sleep 0.5 && kill -9 $br_pid && wait $br_pid
        wait $br_job
        BR_TLS_PORT=$((BR_TLS_PORT + 1))
    done > "$BR_W/ended.txt" 2>/dev/null
    assert_eq "a file over HTTPS is there when its server says that this was all" "cut is not saved: the connection was lost
whole" "$(cat "$BR_W/ended.txt"; ls "$BR_W/ended")"

    # the same server, but its certificate is not on the list
    openssl s_server -accept $BR_TLS_PORT -cert "$BR_W/ec.pem" -key "$BR_W/ec.key" -www -quiet >/dev/null 2>&1 &
    br_pid=$!
    sleep 0.5
    assert_eq "a server whose certificate nobody vouches for is refused" \
        "failed: the secure connection to 127.0.0.1 failed: its certificate was issued by localhost, which this browser does not know" \
        "$(br fetch "https://127.0.0.1:$BR_TLS_PORT/")"
    kill $br_pid 2>/dev/null
    wait $br_pid 2>/dev/null

    # --- revoked certificates
    # An authority made on the spot, with an issuer under it. LibreSSL's
    # s_server has no answers to send along.
    if openssl s_server -help 2>&1 | grep -q -- -status_file; then
        mkdir -p "$BR_W/lists"
        "$BR_W/server" $BR_PORT "$BR_W/lists" >/dev/null 2>&1 &
        br_pid=$!
        source tests/browser/authority.sh
        br_how() { br how "$BR_W/top.pem" "$BR_AT/cookie" "https://127.0.0.1:$BR_TLS_PORT/" "https://127.0.0.1:$BR_TLS_PORT/" "$BR_AT/asked" | tail -n 3; }
        # `br_revoked NAME WANT CERT s_server-options...`: fetch a page
        # twice, then ask which lists the browser wanted, and with what
        # cookies. A cookie for the server of the lists is there.
        br_revoked() {
            local name="$1" want="$2" cert="$3"
            shift 3
            br_against "$cert" br_how -cert_chain "$BR_W/issuer.pem" "$@"
            assert_eq "$name" "$want" "$BR_GOT"
        }
        br_no="failed: the secure connection to 127.0.0.1 failed: its certificate"
        br_day=$(LC_ALL=C date -u "+%-d %B %Y")
        for br_v in 3 2; do
            br_revoked "TLS 1.$br_v: a revoked certificate is refused by the answer that its own server sends" \
                "$br_no (gone) was revoked by OMG Issuer on $br_day
$br_no (gone) was revoked by OMG Issuer on $br_day
200 " gone -tls1_$br_v -status_file "$BR_W/gone.answer"
            br_revoked "TLS 1.$br_v: a good answer saves asking for the list" \
                "200 fine: good by the answer the server sent; OMG Issuer: not on the list of 0
200 fine: good by the answer the server sent; OMG Issuer: not on the list of 0
200 top.crl []" fine -tls1_$br_v -status_file "$BR_W/fine.answer"
        done
        br_revoked "a revoked certificate is refused by its authority's list, fetched once, without cookies" \
            "$br_no (gone) was revoked by OMG Issuer on $br_day
$br_no (gone) was revoked by OMG Issuer on $br_day
200 issuer.crl []" gone
        br_revoked "a certificate that is not on the list is good" \
            "200 fine: not on the list of 2; OMG Issuer: not on the list of 0
200 fine: not on the list of 2; OMG Issuer: not on the list of 0
200 issuer.crl [] top.crl []" fine
        br_revoked "an answer about another certificate is worth nothing" \
            "$br_no (gone) was revoked by OMG Issuer on $br_day
$br_no (gone) was revoked by OMG Issuer on $br_day
200 issuer.crl []" gone -status_file "$BR_W/fine.answer"
        br_revoked "a certificate that promises an answer is refused without one" \
            "$br_no promises proof that it was not revoked, and the server sent none
$br_no promises proof that it was not revoked, and the server sent none
200 " must
        br_revoked "... and good with one" \
            "200 must: good by the answer the server sent; OMG Issuer: not on the list of 0
200 must: good by the answer the server sent; OMG Issuer: not on the list of 0
200 top.crl []" must -status_file "$BR_W/must.answer"
        br_revoked "an authority may have moved its list" \
            "$br_no (moved) was revoked by OMG Issuer on $br_day
$br_no (moved) was revoked by OMG Issuer on $br_day
200 new-place.crl []" moved
        # nothing to connect to, no such list, one that never ends, headers
        # that never end, one that stops after its first byte: the page
        # comes all the same
        for br_c in dead missing endless headers; do
            br_revoked "a list that cannot be had does not keep a page away ($br_c)" \
                "200 $br_c: not known; OMG Issuer: not on the list of 0
200 $br_c: not known; OMG Issuer: not on the list of 0
200 $([ $br_c = missing ] && echo "missing.crl [] ")top.crl []" $br_c
        done
        br_start=$(date +%s)
        br_revoked "... and not for long either (slow)" \
            "200 slow: not known; OMG Issuer: not on the list of 0
200 slow: not known; OMG Issuer: not on the list of 0
200 top.crl []" slow
        br_took=$(($(date +%s) - br_start))
        if [ $br_took -ge 2 ] && [ $br_took -le 15 ]; then
            pass "... for two seconds and a half, once"
        else
            fail "... for two seconds and a half, once" "it took $br_took seconds"
        fi
        br_list top 01
        br_revoked "an issuer that was revoked takes its certificates with it" \
            "$br_no (OMG Issuer) was revoked by OMG Top on $br_day
$br_no (OMG Issuer) was revoked by OMG Top on $br_day
200 issuer.crl [] top.crl []" fine
        br_revoked "... also when the list about the certificate itself is slow" \
            "$br_no (OMG Issuer) was revoked by OMG Top on $br_day
$br_no (OMG Issuer) was revoked by OMG Top on $br_day
200 top.crl []" slow
        curl -s -m 5 "$BR_AT/quit" >/dev/null 2>&1
        kill $br_pid 2>/dev/null
        wait $br_pid 2>/dev/null
    else
        echo "  (this openssl cannot send answers about certificates: revoked ones not tested over a line)"
    fi
else
    echo "  (no openssl here, or Windows: the handshakes are not tested)"
fi
