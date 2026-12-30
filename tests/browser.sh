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

# The same letters on every machine: the fonts of the repository, and none of
# the system's.
export OMG_FONTS=tools/draw/fonts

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
br_build addresses tests/browser/addresses.omg
br_build letters tests/browser/letters.omg
br_build liar tests/browser/liar.omg
br_build noise tests/browser/noise.omg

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

# 7352 questions of Project Wycheproof, made to catch the mistakes that
# code like this is known to make. A run takes about a minute of one
# processor, so four files are done at a time.
br_built wycheproof
assert_eq "the Wycheproof vectors: ciphers, key agreement, signatures" \
"aes_cbc_pkcs5_test: 216, wrong: 0
aes_gcm_test: 316, wrong: 0
aes_wrap_test: 165, wrong: 0
chacha20_poly1305_test: 316, wrong: 0
ecdh_secp256r1_ecpoint_test: 355, wrong: 0
ecdh_secp384r1_ecpoint_test: 790, wrong: 0
ecdh_secp521r1_ecpoint_test: 661, wrong: 0
ecdsa_secp256r1_sha256_p1363_test: 262, wrong: 0
ecdsa_secp256r1_sha256_test: 484, wrong: 0
ecdsa_secp256r1_sha512_test: 554, wrong: 0
ecdsa_secp384r1_sha384_test: 504, wrong: 0
ecdsa_secp521r1_sha512_test: 542, wrong: 0
hkdf_sha256_test: 86, wrong: 0
hkdf_sha384_test: 83, wrong: 0
hmac_sha1_test: 170, wrong: 0
hmac_sha256_test: 174, wrong: 0
hmac_sha384_test: 174, wrong: 0
rsa_oaep_2048_sha1_mgf1sha1_test: 36, wrong: 0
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
    "its certificate was issued by OMG Test Issuer, which this computer does not know" \
    "$(br cert $BR_PKI/chain.pem site.test $BR_NOW)"
assert_contains "a certificate from the future is refused" "is not valid before" \
    "$(br cert $BR_PKI/chain.pem site.test 1000000000 $BR_PKI/root.pem)"
assert_contains "a certificate that ran out is refused" "(site.test) ran out on" \
    "$(br cert $BR_PKI/chain-short.pem site.test 1900000000 $BR_PKI/root.pem)"
assert_eq "a chain with a link missing is refused" \
    "its certificate was issued by OMG Test Issuer, which this computer does not know" \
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
    "its certificate was issued by site.test, which this computer does not know" \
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
    "its certificate sets a condition this computer does not know" \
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
br_built addresses
assert_eq "8645 public questions about addresses, names of servers in all alphabets, types and data: addresses" "urls: 869, wrong: 0
setters: 274, wrong: 0
names: 6389, wrong: 0
mimes: 955, wrong: 0
base64: 80, wrong: 0
data: 78, wrong: 0" \
    "$("$BR_W/addresses" tests/browser/addresses 2>&1 | tr -d '\r')"
br_built letters
assert_eq "kinds, capitals, small letters and normal forms of all characters, as in Chromium" "1047 asked, 0 wrong" \
    "$("$BR_W/letters" tests/browser/letters.txt 2>&1 | tr -d '\r')"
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
assert_eq "... and those of Chromium for the texts of html5lib-tests" "1692 trees, 0 wrong" \
    "$(br trees tests/browser/trees/html5lib.txt)"
assert_eq "... and for texts made up at random" "1000 trees, 0 wrong" "$(br trees tests/browser/trees/random.txt)"
assert_eq "39 encodings are read, written and noticed as in Chromium" "1299 texts, 0 wrong" \
    "$(br charsets tests/browser/charsets.txt)"
assert_eq "where lines may end within words (UAX #14), and what styles change in that, as in Chromium" \
    "1826 texts, 0 wrong" "$(br breaks tests/browser/breaks.txt)"
assert_eq "sums and colours in style sheets come to what they do in Chromium" "352 values, 0 wrong" \
    "$(br values tests/browser/values.txt)"
assert_eq "texts of styles, selectors and rules as scripts read them in Chromium" "2811 texts, 0 wrong" \
    "$(br texts tests/browser/texts.txt)"
assert_eq "the same rules win as in Chromium" "92 style sheets, 0 wrong" \
    "$(br sheets tests/browser/sheets.txt)"
if [ "$(br fonts)" = "found" ]; then
    assert_eq "lists, counters and quotation marks are written as in Chromium" "290 pages, 0 wrong" \
        "$(br written tests/browser/written.txt)"
    assert_eq "pages without a doctype follow the older rules as in Chromium" "390 pages, 0 wrong" \
        "$(br whole tests/browser/whole.txt)"
fi
assert_eq "a gzip file unpacks to what was packed" \
    "14740 cd6584ac61db682c9ff7e4e8a0cb9db59aa6015c9b924caef45b7f770628d936" \
    "$(br gunzip tests/browser/pages/twenty.gz)"
assert_eq "what servers say in heads, damaged 30,000 times at random" "nothing went wrong" "$(br heads 1 30000)"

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
        "f4dcee0048aff3c589773311c09cfbffceec38729ee8d2885b3538e0b962c778" "$(br sum "$BR_W/paint.png")"

    # drawings and photos in every way that pages show them, round corners,
    # menus, things that are cut off or see-through
    "$BR_W/browser" tests/browser/shown/page.html --page-only --size 800x1339 \
        --screenshot "$BR_W/shown.png" >/dev/null 2>&1
    assert_eq "pictures and drawings look as in Chromium" "91 parts, 0 differ" \
        "$(br alike "$BR_W/shown.png" tests/browser/shown/chromium.png 133 103 1.5)"
    # and boxes that are moved, turned, scaled and slanted, newer colours
    "$BR_W/browser" tests/browser/shown/moved.html --page-only --size 800x515 \
        --screenshot "$BR_W/moved.png" >/dev/null 2>&1
    assert_eq "boxes are moved and turned as in Chromium" "35 parts, 0 differ" \
        "$(br alike "$BR_W/moved.png" tests/browser/shown/moved.png 133 103 1.5)"
    # and what is behind the content of a box: gradients, shadows, borders,
    # masks, filters, glass
    "$BR_W/browser" tests/browser/shown/behind.html --page-only --size 800x1236 \
        --screenshot "$BR_W/behind.png" >/dev/null 2>&1
    assert_eq "backgrounds, borders, shadows and filters look as in Chromium" "84 parts, 0 differ" \
        "$(br alike "$BR_W/behind.png" tests/browser/shown/behind.png 133 103 1.5)"

    # and boxes on their way from one look to another, each stopped at some time
    "$BR_W/browser" tests/browser/shown/midway.html --page-only --size 800x618 \
        --screenshot "$BR_W/midway.png" >/dev/null 2>&1
    assert_eq "what moves looks as in Chromium half way" "42 parts, 0 differ" \
        "$(br alike "$BR_W/midway.png" tests/browser/shown/midway.png 133 103 1.5)"

    # and boxes that scroll, after a script has scrolled them
    "$BR_W/browser" tests/browser/shown/rolled.html --page-only --size 800x721 \
        --screenshot "$BR_W/rolled.png" >/dev/null 2>&1
    assert_eq "boxes that scroll, stick and stay look as in Chromium" "49 parts, 0 differ" \
        "$(br alike "$BR_W/rolled.png" tests/browser/shown/rolled.png 133 103 1.5)"
    # ... and with the older word for "no bars"
    sed 's/^\* { scrollbar-width: none }/::-webkit-scrollbar { display: none }/' tests/browser/shown/rolled.html > "$BR_W/bare.html"
    "$BR_W/browser" "$BR_W/bare.html" --page-only --size 800x721 --screenshot "$BR_W/bare.png" >/dev/null 2>&1
    assert_eq "::-webkit-scrollbar { display: none } leaves out the bars" "$(br sum "$BR_W/rolled.png")" "$(br sum "$BR_W/bare.png")"

    # and things that are larger than any screen, of which a part is seen
    "$BR_W/browser" tests/browser/shown/large.html --page-only --size 800x412 \
        --screenshot "$BR_W/large.png" >/dev/null 2>&1
    assert_eq "enormous boxes, shadows and pictures look as in Chromium" "28 parts, 0 differ" \
        "$(br alike "$BR_W/large.png" tests/browser/shown/large.png 133 103 1.5)"

    # and what scripts have drawn on canvases, in boxes of every shape
    "$BR_W/browser" tests/browser/shown/canvas.html --page-only --size 800x309 --wait 20000 \
        --screenshot "$BR_W/canvas.png" >/dev/null 2>&1
    assert_eq "canvases look as in Chromium" "21 parts, 0 differ" \
        "$(br alike "$BR_W/canvas.png" tests/browser/shown/canvas.png 133 103 1.5)"

    # and the lines under, over and through text; the text itself cannot be seen
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/shown/lines.html --page-only --size 800x515 \
        --screenshot "$BR_W/lines.png" >/dev/null 2>&1
    assert_eq "lines under text look as in Chromium" "35 parts, 0 differ" \
        "$(br alike "$BR_W/lines.png" tests/browser/shown/lines.png 133 103 1.5)"
    "$BR_W/browser" tests/browser/shown/ontop.html --page-only --size 800x309 --screenshot "$BR_W/ontop.png" >/dev/null 2>&1
    assert_eq "popovers and dialogs stand above the page as in Chromium" "21 parts, 0 differ" \
        "$(br alike "$BR_W/ontop.png" tests/browser/shown/ontop.png 133 103 1.5)"
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/shown/dark.html --page-only --size 800x309 --screenshot "$BR_W/dark.png" >/dev/null 2>&1
    assert_eq "controls and pages in the dark look as in Chromium" "21 parts, 0 differ" \
        "$(br alike "$BR_W/dark.png" tests/browser/shown/dark.png 133 103 1.5)"
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/shown/mixed.html --page-only --size 800x721 --wait 100 --screenshot "$BR_W/mixed.png" >/dev/null 2>&1
    assert_eq "colours that are mixed look as in Chromium" "49 parts, 0 differ" \
        "$(br alike "$BR_W/mixed.png" tests/browser/shown/mixed.png 133 103 1.5)"
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/shown/many.html --page-only --size 800x309 --screenshot "$BR_W/many.png" >/dev/null 2>&1
    assert_eq "hundreds of pictures and style sheets are all fetched" "21 parts, 0 differ" \
        "$(br alike "$BR_W/many.png" tests/browser/shown/many.png 133 103 1.5)"
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/shown/handed.html --page-only --size 800x309 --screenshot "$BR_W/handed.png" >/dev/null 2>&1
    assert_eq "masks, clips, patterns and markers inherit from where they stand" "21 parts, 0 differ" \
        "$(br alike "$BR_W/handed.png" tests/browser/shown/handed.png 133 103 1.5)"
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/shown/staying.html --page-only --size 800x412 --screenshot "$BR_W/staying.png" >/dev/null 2>&1
    assert_eq "backgrounds that are fixed are laid out in the window" "28 parts, 0 differ" \
        "$(br alike "$BR_W/staying.png" tests/browser/shown/staying.png 133 103 1.5)"
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/shown/staying.html --page-only --size 800x412 --scroll 150 --screenshot "$BR_W/stayed.png" >/dev/null 2>&1
    assert_eq "and stay there when the page scrolls" "28 parts, 0 differ" \
        "$(br alike "$BR_W/stayed.png" tests/browser/shown/stayed.png 133 103 1.5)"
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/shown/bordered.html --page-only --size 800x515 --screenshot "$BR_W/bordered.png" >/dev/null 2>&1
    assert_eq "pictures as borders look as in Chromium" "35 parts, 0 differ" \
        "$(br alike "$BR_W/bordered.png" tests/browser/shown/bordered.png 133 103 1.5)"
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/shown/columns.html --page-only --size 800x412 --screenshot "$BR_W/columns.png" >/dev/null 2>&1
    assert_eq "text in columns, and boxes that go on in the next one, look as in Chromium" "28 parts, 0 differ" \
        "$(br alike "$BR_W/columns.png" tests/browser/shown/columns.png 133 103 1.5)"
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/shown/fields.html --page-only --size 800x618 --screenshot "$BR_W/fields.png" >/dev/null 2>&1
    assert_eq "what empty fields say, buttons for files and what is selected look as in Chromium" "42 parts, 0 differ" \
        "$(br alike "$BR_W/fields.png" tests/browser/shown/fields.png 133 103 1.5)"

    # Letters filled with a gradient, behind other things in the same line:
    # as if those were empty.
    br_letters() {
        printf '<!DOCTYPE html><p style="font:40px/60px sans-serif;margin:0"><span style="display:inline-block;width:50px;height:20px;vertical-align:top;font-size:9px;color:#fff">%s</span>%s<span style="background:linear-gradient(90deg,red,blue);background-clip:text;color:transparent">%s</span>' "$@" >"$BR_W/letters.html"
        "$BR_W/browser" "$BR_W/letters.html" --page-only --size 300x60 --screenshot "$BR_W/letters.png" >/dev/null 2>&1
        br sum "$BR_W/letters.png"
    }
    br_plain="$(br_letters "" '<span style="display:inline-block;width:20px;height:20px"></span>' Letters)"
    assert_eq "letters filled with colours, whatever else is in their line" "$br_plain" \
        "$(br_letters AAA '<svg width=20 height=20></svg>' Letters)"
    assert_eq "... and they are there" "yes" \
        "$([ "$br_plain" != "$(br_letters "" "" "")" ] && echo yes)"

    # The page with text: with the fonts that come with OMG and no others.
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/pages/text.html --page-only --size 330x300 \
        --screenshot "$BR_W/text.png" >/dev/null 2>&1
    assert_eq "... and so is one with text, in our own fonts" \
        "4737424f82b5c4679347424fe91151fc4a54d5aa589820d54af6339b07634afb" "$(br sum "$BR_W/text.png")"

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
        "875e6face8d438e2e36e9dd35e6d02ff70d7cd98ae10a306d6e0c1a088c853f9" "$(br sum "$BR_W/ways.png")"
    OMG_FONTS=tools/draw/fonts "$BR_W/browser" tests/browser/pages/scripts.html --page-only --size 480x640 \
        --screenshot "$BR_W/scripts.png" >/dev/null 2>&1
    assert_eq "... and so are Hindi, Khmer, Burmese and others" \
        "eab48fd15f9dded35454ef532ca6c5730ff65b4e1b2c9eee4da64a7c91ea8193" "$(br sum "$BR_W/scripts.png")"

    "$BR_W/browser" tests/browser/pages/dom.html --screenshot "$BR_W/dom.png" >/dev/null 2>&1
    assert_eq "a page with text is drawn (the window as a PNG file)" "89504e47" \
        "$(head -c 4 "$BR_W/dom.png" 2>/dev/null | od -An -tx1 | tr -d ' \n')"
    # Values that make no sense, each of which has ended the browser once,
    # or kept it busy for ever.
    br_absurd() {
        local line n=0
        while IFS= read -r line; do
            n=$((n + 1))
            printf '<!DOCTYPE html>%s<script>for (const e of document.querySelectorAll("*")) e.getBoundingClientRect()</script>' \
                "$line" >"$BR_W/absurd.html"
            "$BR_W/browser" "$BR_W/absurd.html" --verbose --size 900x700 \
                --screenshot "$BR_W/absurd.png" >"$BR_W/absurd.log" 2>&1 || echo "line $n ends with $?"
            # (that a page is not locked in is no mistake of this page: Windows cannot do it)
            grep -v '^the page is not locked in: ' "$BR_W/absurd.log" | grep -q 'Error: ' && echo "line $n cannot be shown"
        done <tests/browser/absurd.txt
        echo "$n pages"
    }
    assert_eq "absurd sizes and colours do not stop the browser" "29 pages" "$(br_absurd)"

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
assert_eq "... and one in Brotli" "200 text/plain $BR_AT/brotli
squeezed, then sent" "$(br fetch $BR_AT/brotli)"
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

# Patterns that would run for years, or keep more than there is room for, end with an error.
printf '%s\n' 'for (const f of [() => /(a+)+b/.test("a".repeat(40)), () => /(?:(a)|b)*c/.test("ab".repeat(3000000))]) {' \
    '    try { console.log(f()) } catch (e) { console.log(e.name) }' '}' > "$BR_W/endless.js"
assert_eq "regular expressions that would never end are given up" "Error RangeError" \
    "$("$BR_W/js" "$BR_W/endless.js" 2>&1 | tr -d '\r' | tr '\n' ' ' | sed 's/ $//')"

# Then pages, whose scripts print with console.log; want/js-*.txt is
# what Chromium prints for the same page. The boxes these pages ask
# the size of hold no text. `br_page ADDRESS`: what the page printed,
# without what the browser itself says about a file it could not get.
# --wait is only the most that a page has, for slow machines.
br_page() {
    "$BR_W/browser" --console --dump --wait 30000 "$@" 2>&1 | tr -d '\r' |
        sed '/^<!DOCTYPE/,$d;/^<html>/,$d' |
        grep -v '^Could not \(load the \|fetch\)\|^The rules of this page do not\|^Failed to load module\|^Ignored an import map\|^An import map has\|^A script has no'
}
if [ "$(br fonts)" = "found" ]; then
    assert_eq "scripts read and change the page as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-dom.txt)" "$(br_page tests/browser/pages/js/dom.html)"
    assert_eq "crypto.getRandomValues() fills typed arrays, and nothing around them" \
        "$(tr -d '\r' < tests/browser/want/js-random.txt)" "$(br_page tests/browser/pages/js/random.html)"
    assert_eq "events, forms, timers, styles and sizes as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-events.txt)" "$(br_page tests/browser/pages/js/events.html)"
    assert_eq "what scripts learn about drawings, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-drawing.txt)" "$(br_page tests/browser/pages/js/drawing.html)"
    assert_eq "scripts learn where boxes are that have been moved, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-moved.txt)" "$(br_page tests/browser/pages/js/moved.html)"
    assert_eq "newer rules of style sheets, seen from a script" \
        "$(tr -d '\r' < tests/browser/want/js-rules.txt)" "$(br_page tests/browser/pages/js/rules.html)"
    assert_eq "what scripts are told about styles, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-computed.txt)" "$(br_page tests/browser/pages/js/computed.html)"
    assert_eq "element.style and getComputedStyle() as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-style.txt)" \
        "$(br_page --page-only --size 1280x720 tests/browser/pages/js/style.html)"
    assert_eq "small things that the scripts of real sites ask for, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-sites-ask.txt)" "$(br_page tests/browser/pages/js/sites-ask.html)"
    assert_eq "promises have their turn between those who hear of an event, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-jobs.txt)" "$(br_page tests/browser/pages/js/jobs.html)"
    assert_eq "small interfaces beside the document: locks, storage, subtitles, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-beside.txt)" "$(br_page tests/browser/pages/js/beside.html)"
    assert_eq "text in drawings" \
        "$(tr -d '\r' < tests/browser/want/js-drawn-text.txt)" "$(br_page tests/browser/pages/js/drawn-text.html)"
    assert_eq "lengths, points and transformations of drawings" \
        "$(tr -d '\r' < tests/browser/want/js-drawn-dom.txt)" "$(br_page tests/browser/pages/js/drawn-dom.html)"
    assert_eq "text-wrap: which word each line begins with" \
        "$(tr -d '\r' < tests/browser/want/js-text-wrap.txt)" "$(br_page tests/browser/pages/js/text-wrap.html)"
    assert_eq "container queries are answered as Chromium answers them" \
        "$(tr -d '\r' < tests/browser/want/js-containers.txt)" "$(br_page tests/browser/pages/js/containers.html)"
    assert_eq "what scripts hear of the lines under text" \
        "$(tr -d '\r' < tests/browser/want/js-text-lines.txt)" "$(br_page tests/browser/pages/js/text-lines.html)"
    assert_eq "popovers: open and shut, one closes another, the events, and buttons that do it without a script, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-popovers.txt)" "$(br_page tests/browser/pages/js/popovers.html)"
    assert_eq "dialogs, their events and where the keyboard goes; <details> that share a name, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-dialogs.txt)" "$(br_page tests/browser/pages/js/dialogs.html)"
    assert_eq "what is in a <template> of the page can be asked for before it is anywhere, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-template-parts.txt)" "$(br_page tests/browser/pages/js/template-parts.html)"
    assert_eq "empty frames: what a page finds in their window and document, and writes there, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-frames-empty.txt)" "$(br_page tests/browser/pages/js/frames-empty.html)"
    assert_eq "words that a font draws as one picture" \
        "$(tr -d '\r' < tests/browser/want/js-font-icons.txt)" "$(br_page tests/browser/pages/js/font-icons.html)"
    assert_eq ":has() while the page changes" \
        "$(tr -d '\r' < tests/browser/want/js-has-changes.txt)" "$(br_page tests/browser/pages/js/has-changes.html)"
    assert_eq ":has() and trees in the shadow" \
        "$(tr -d '\r' < tests/browser/want/js-has-shadow.txt)" "$(br_page tests/browser/pages/js/has-shadow.html)"
    assert_eq "styles while the page changes" \
        "$(tr -d '\r' < tests/browser/want/js-style-changes.txt)" "$(br_page tests/browser/pages/js/style-changes.html)"
    assert_eq "what content comes to, for scripts" \
        "$(tr -d '\r' < tests/browser/want/js-content-told.txt)" "$(br_page tests/browser/pages/js/content-told.html)"
    assert_eq "styles in shadow trees while the page changes" \
        "$(tr -d '\r' < tests/browser/want/js-style-shadows.txt)" "$(br_page tests/browser/pages/js/style-shadows.html)"
    assert_eq "what this is in callbacks" \
        "$(tr -d '\r' < tests/browser/want/js-this-of.txt)" "$(br_page tests/browser/pages/js/this-of.html)"
    assert_eq "word-spacing: how wide texts are, and where lines end" \
        "$(tr -d '\r' < tests/browser/want/js-word-gaps.txt)" "$(br_page tests/browser/pages/js/word-gaps.html)"
    assert_eq "text is as wide as its font has it, with pairs moved together: lines end where they do in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-widths.txt)" "$(br_page tests/browser/pages/js/widths.html)"
    assert_eq "what is placed goes by the height that the box around it gets late, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-late-heights.txt)" "$(br_page tests/browser/pages/js/late-heights.html)"
    assert_eq "flex boxes in flex boxes that are higher than what is in them, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-flex-nested.txt)" "$(br_page tests/browser/pages/js/flex-nested.html)"
    assert_eq "currentcolor is inherited as this word, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-own-colours.txt)" "$(br_page tests/browser/pages/js/own-colours.html)"
    assert_eq "pictures in shadow trees: they come like any other" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-pictures.txt)" "$(br_page tests/browser/pages/js/shadows-pictures.html)"
    assert_eq "BMP, ICO and AVIF pictures: which one, how large, every dot, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-old-pictures.txt)" "$(br_page tests/browser/pages/js/old-pictures.html)"
    assert_eq "document.all is there and passes for undefined" \
        "$(tr -d '\r' < tests/browser/want/js-all-there.txt)" "$(br_page tests/browser/pages/js/all-there.html)"
    assert_eq "element.hidden: what the values of scripts mean" \
        "$(tr -d '\r' < tests/browser/want/js-hidden-values.txt)" "$(br_page tests/browser/pages/js/hidden-values.html)"
    assert_eq "documents in XML are read and written" \
        "$(tr -d '\r' < tests/browser/want/js-xml-text.txt)" "$(br_page tests/browser/pages/js/xml-text.html)"
    assert_eq "what descriptors say of the window, and other functions that scripts take, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-window-told.txt)" "$(br_page tests/browser/pages/js/window-told.html)"
    assert_eq "links that bring no rules are told of, and change none, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-links-early.txt)" "$(br_page tests/browser/pages/js/links-early.html)"
    assert_eq "what @scope reaches and what weighs more there, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-scopes.txt)" "$(br_page tests/browser/pages/js/scopes.html)"
    assert_eq "rules of @scope as scripts see them, and @supports at-rule(), as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-scopes-rules.txt)" "$(br_page tests/browser/pages/js/scopes-rules.html)"
    assert_eq "@scope without a start, in shadow trees, and when names change, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-scopes-changed.txt)" "$(br_page tests/browser/pages/js/scopes-changed.html)"
    assert_eq "random rules in @scope, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-scopes-random.txt)" "$(br_page tests/browser/pages/js/scopes-random.html)"
    assert_eq "custom properties that are inherited and that are not, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-own-layers.txt)" "$(br_page tests/browser/pages/js/own-layers.html)"
    assert_eq "an element that becomes a container is measured when a script asks, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-containers-late.txt)" "$(br_page tests/browser/pages/js/containers-late.html)"
    assert_eq "tabs are as wide as tab-size says" \
        "$(tr -d '\r' < tests/browser/want/js-tab-size.txt)" "$(br_page tests/browser/pages/js/tab-size.html)"
    assert_eq "color-scheme and light-dark() choose colours" \
        "$(tr -d '\r' < tests/browser/want/js-dark-colours.txt)" "$(br_page tests/browser/pages/js/dark-colours.html)"
    assert_eq "a page says in <meta> whether it is dark" \
        "$(tr -d '\r' < tests/browser/want/js-page-scheme.txt)" "$(br_page tests/browser/pages/js/page-scheme.html)"
    assert_eq "room between letters in hundredths, and what may be selected" \
        "$(tr -d '\r' < tests/browser/want/js-letters-apart.txt)" "$(br_page tests/browser/pages/js/letters-apart.html)"
    assert_eq "frame, rules, border and bordercolor of tables" \
        "$(tr -d '\r' < tests/browser/want/js-table-lines.txt)" "$(br_page tests/browser/pages/js/table-lines.html)"
    assert_eq "any text is a colour in old attributes" \
        "$(tr -d '\r' < tests/browser/want/js-old-colours.txt)" "$(br_page tests/browser/pages/js/old-colours.html)"
    assert_eq "properties of columns are read, told and written" \
        "$(tr -d '\r' < tests/browser/want/js-columns-words.txt)" "$(br_page tests/browser/pages/js/columns-words.html)"
    assert_eq "boxes stand in columns" \
        "$(tr -d '\r' < tests/browser/want/js-columns-boxes.txt)" "$(br_page tests/browser/pages/js/columns-boxes.html)"
    assert_eq "orphans and widows" \
        "$(tr -d '\r' < tests/browser/want/js-columns-lines.txt)" "$(br_page tests/browser/pages/js/columns-lines.html)"
    assert_eq "columns with everything in them" \
        "$(tr -d '\r' < tests/browser/want/js-columns-mixed.txt)" "$(br_page tests/browser/pages/js/columns-mixed.html)"
    assert_eq "grids that stand in the columns and rows of the grid around them" \
        "$(tr -d '\r' < tests/browser/want/js-subgrid.txt)" "$(br_page tests/browser/pages/js/subgrid.html)"
    assert_eq "what subgrid says" \
        "$(tr -d '\r' < tests/browser/want/js-subgrid-words.txt)" "$(br_page tests/browser/pages/js/subgrid-words.html)"
    assert_eq "styles of ::placeholder, ::file-selector-button and ::selection" \
        "$(tr -d '\r' < tests/browser/want/js-field-parts.txt)" "$(br_page tests/browser/pages/js/field-parts.html)"
    assert_eq "::first-letter has a box of its own" \
        "$(tr -d '\r' < tests/browser/want/js-first-letters.txt)" "$(br_page tests/browser/pages/js/first-letters.html)"
    assert_eq "which signs belong to the first letter" \
        "$(tr -d '\r' < tests/browser/want/js-first-signs.txt)" "$(br_page tests/browser/pages/js/first-signs.html)"
    assert_eq "a first letter in a box of its own is still part of its text" \
        "$(tr -d '\r' < tests/browser/want/js-first-chosen.txt)" "$(br_page tests/browser/pages/js/first-chosen.html)"
    assert_eq "backgrounds say how they are mixed" \
        "$(tr -d '\r' < tests/browser/want/js-mixing-words.txt)" "$(br_page tests/browser/pages/js/mixing-words.html)"
    assert_eq "border-image is read, told and written" \
        "$(tr -d '\r' < tests/browser/want/js-border-pictures.txt)" "$(br_page tests/browser/pages/js/border-pictures.html)"
    assert_eq "a style that is set step by step" \
        "$(tr -d '\r' < tests/browser/want/js-style-steps.txt)" "$(br_page tests/browser/pages/js/style-steps.html)"
    assert_eq "lines are as high as in Chromium, to the 64th of a pixel" \
        "$(tr -d '\r' < tests/browser/want/js-line-heights.txt)" "$(br_page tests/browser/pages/js/line-heights.html)"
    assert_eq "vertical-align puts text and boxes where Chromium does" \
        "$(tr -d '\r' < tests/browser/want/js-line-places.txt)" "$(br_page tests/browser/pages/js/line-places.html)"
    assert_eq "fields and buttons are as high as their lines" \
        "$(tr -d '\r' < tests/browser/want/js-line-fields.txt)" "$(br_page tests/browser/pages/js/line-fields.html)"
    assert_eq "var(), env() and what CSS.supports() says, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-asked.txt)" "$(br_page tests/browser/pages/js/asked.html)"
    assert_eq "scripts read and change style sheets and their rules as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-sheets.txt)" "$(br_page tests/browser/pages/js/sheets.html)"
    assert_eq "300 style sheets made up at random do to a page what they do in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-cuts.txt)" "$(br_page tests/browser/pages/js/cuts.html)"
    assert_eq "elements that scripts define, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-customs.txt)" "$(br_page tests/browser/pages/js/customs.html)"
    assert_eq "... whose constructors do what they may not" \
        "$(tr -d '\r' < tests/browser/want/js-customs-made.txt)" "$(br_page tests/browser/pages/js/customs-made.html)"
    assert_eq "... what they are told when the page changes" \
        "$(tr -d '\r' < tests/browser/want/js-customs-hear.txt)" "$(br_page tests/browser/pages/js/customs-hear.html)"
    assert_eq "... when the parser meets them" \
        "$(tr -d '\r' < tests/browser/want/js-customs-parsed.txt)" "$(br_page tests/browser/pages/js/customs-parsed.html)"
    assert_eq "... and on 12 pages made up at random that change while they change" \
        "$(tr -d '\r' < tests/browser/want/js-customs-wild.txt)" "$(br_page tests/browser/pages/js/customs-wild.html)"
    assert_eq "fields of forms that scripts make (attachInternals), as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-internals.txt)" "$(br_page tests/browser/pages/js/internals.html)"
    assert_eq "... in forms that change, are sent and reset" \
        "$(tr -d '\r' < tests/browser/want/js-internals-form.txt)" "$(br_page tests/browser/pages/js/internals-form.html)"
    assert_eq "... and moved about at random" \
        "$(tr -d '\r' < tests/browser/want/js-internals-wild.txt)" "$(br_page tests/browser/pages/js/internals-wild.html)"
    assert_eq "what a shadow root is and says of itself, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows.txt)" "$(br_page tests/browser/pages/js/shadows.html)"
    assert_eq "events on their way through shadow trees, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-hear.txt)" "$(br_page tests/browser/pages/js/shadows-hear.html)"
    assert_eq "what slots show, and when they tell of it, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-slots.txt)" "$(br_page tests/browser/pages/js/shadows-slots.html)"
    assert_eq "slots that are moved, renamed and taken out tell of it, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-moved.txt)" "$(br_page tests/browser/pages/js/shadows-moved.html)"
    assert_eq "what a slot has of its own changes, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-inside.txt)" "$(br_page tests/browser/pages/js/shadows-inside.html)"
    assert_eq "slots tell of what they show when their trees come with a piece of HTML, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-come.txt)" "$(br_page tests/browser/pages/js/shadows-come.html)"
    assert_eq "styles in shadow trees and from outside of them, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-look.txt)" "$(br_page tests/browser/pages/js/shadows-look.html)"
    assert_eq "selectors about the host, slots and parts, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-match.txt)" "$(br_page tests/browser/pages/js/shadows-match.html)"
    assert_eq "nested rules, observers and copies of shadow trees, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-scope.txt)" "$(br_page tests/browser/pages/js/shadows-scope.html)"
    assert_eq "shadow trees in the HTML of a page, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-declared.txt)" "$(br_page tests/browser/pages/js/shadows-declared.html)"
    assert_eq "the focus in shadow trees, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-focus.txt)" "$(br_page tests/browser/pages/js/shadows-focus.html)"
    assert_eq "forms and fields in shadow trees, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-forms.txt)" "$(br_page tests/browser/pages/js/shadows-forms.html)"
    assert_eq "the text of elements with slots, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-text.txt)" "$(br_page tests/browser/pages/js/shadows-text.html)"
    assert_eq "40 pages of shadow trees made up at random, changed and measured, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-shadows-wild.txt)" "$(br_page --wait 20000 tests/browser/pages/js/shadows-wild.html)"
    assert_eq "all: initial, inherit and unset, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-all-initial.txt)" "$(br_page tests/browser/pages/js/all-initial.html)"
    assert_eq "revert and revert-layer, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-all-revert.txt)" "$(br_page tests/browser/pages/js/all-revert.html)"
    assert_eq "where inline elements stand, whatever is in them, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-rects-inline.txt)" "$(br_page tests/browser/pages/js/rects-inline.html)"
    assert_eq "offsets with room around the whole page, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-offsets.txt)" "$(br_page tests/browser/pages/js/offsets.html)"
    assert_eq "widths of borders that are inherited, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-borders-inherited.txt)" "$(br_page tests/browser/pages/js/borders-inherited.html)"
    assert_eq "what is under a point beside boxes that are too small, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-heights-point.txt)" "$(br_page tests/browser/pages/js/heights-point.html)"
    assert_eq "the words of an attribute as a list (classList), as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-tokens.txt)" "$(br_page tests/browser/pages/js/tokens.html)"
    assert_eq "floats in a line, margins that are auto, sizes of letters as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-places.txt)" "$(br_page tests/browser/pages/js/places.html)"
    assert_eq "where boxes go on 829 small pages, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-layout.txt)" "$(br_page tests/browser/pages/js/layout.html)"
    assert_eq "100 pages with boxes that scroll, stick and stay, scrolled by scripts, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-rolls.txt)" "$(br_page --page-only --size 500x400 tests/browser/pages/js/rolls.html)"
    assert_eq "scripts, a focus and an address scroll boxes as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-reach.txt)" "$(br_page --page-only --size 900x700 tests/browser/pages/js/reach.html)"
    assert_eq "spans with blocks in them, words above others, texts cut off with three dots, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-spans.txt)" "$(OMG_FONTS=tools/draw/fonts br_page --page-only --size 900x700 tests/browser/pages/js/spans.html)"
    # (with the fonts of this repository, so that each letter is as wide as in the answers)
    assert_eq "where 426 lines and columns of words end, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-lines.txt)" "$(OMG_FONTS=tools/draw/fonts br_page tests/browser/pages/js/lines.html)"
    assert_eq "lines that end beside elements, pictures, <wbr> and soft hyphens, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-breaks.txt)" "$(OMG_FONTS=tools/draw/fonts br_page tests/browser/pages/js/breaks.html)"
    assert_eq "... and in 957 pieces of HTML made up at random" \
        "$(tr -d '\r' < tests/browser/want/js-breaks-wild.txt)" \
        "$(OMG_FONTS=tools/draw/fonts br_page --wait 20000 tests/browser/pages/js/breaks-wild.html)"
    assert_eq "what rules may say of the fonts of a page (@font-face), as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-webfonts-rules.txt)" "$(br_page tests/browser/pages/js/webfonts-rules.html)"
    assert_eq "... which of its fonts each of 128 texts is written in" \
        "$(tr -d '\r' < tests/browser/want/js-webfonts-wild.txt)" "$(OMG_FONTS=tools/draw/fonts br_page tests/browser/pages/js/webfonts-wild.html)"
    assert_eq "... and what scripts do with them: FontFace, document.fonts" \
        "$(tr -d '\r' < tests/browser/want/js-webfonts.txt)" "$(OMG_FONTS=tools/draw/fonts br_page tests/browser/pages/js/webfonts.html)"
    assert_eq "... when memory is collected after every timer, too" \
        "$(tr -d '\r' < tests/browser/want/js-webfonts.txt)" "$(OMG_FONTS=tools/draw/fonts br_page --collect-always tests/browser/pages/js/webfonts.html)"
    # <canvas>: br_canvas NAME [ARGUMENT...]
    br_canvas() {
        local page="tests/browser/pages/js/canvas-$1.html"
        shift
        OMG_FONTS=tools/draw/fonts br_page "$@" "$page"
    }
    for br_part in "state: what a canvas remembers, what can be written into it, and every mistake" \
        "pixels: single pixels, boxes, pictures, patterns, and what is mixed with what is there" \
        "paths: which of 17,500 points lie inside of 70 paths and lines, Path2D" \
        "text: how wide and how high texts are, and where they stand" \
        "matrix: DOMMatrix, DOMPoint and what is written in transform" \
        "others: OffscreenCanvas, ImageBitmap, toBlob, and what is sent to others" \
        "drawings: 132 drawings made up at random look alike" \
        "wild: 12,000 steps with numbers up to Infinity"; do
        br_name="${br_part%%:*}"
        assert_eq "<canvas>, ${br_part#*: }, as in Chromium" \
            "$(tr -d '\r' < "tests/browser/want/js-canvas-$br_name.txt")" "$(br_canvas "$br_name")"
    done
    assert_eq "... when memory is collected at every chance, too" \
        "$(cat tests/browser/want/js-canvas-{state,others,matrix}.txt | tr -d '\r')" \
        "$(for br_part in state others matrix; do br_canvas $br_part --collect-always; done)"
    # what is drawn is shown without a new layout of the page
    printf '%s' '<canvas id=c></canvas><p>text<script>var n = 0, x = c.getContext("2d"); requestAnimationFrame(function step() { x.fillRect(n * 9, n * 9, 8, 8); if (++n < 20) requestAnimationFrame(step); else console.log("drawn " + n) })</script>' > "$BR_W/frames.html"
    assert_eq "20 pictures on a canvas cost no layout of the page" "drawn 20 1 layouts" \
        "$("$BR_W/browser" --verbose --console --dump --wait 20000 "$BR_W/frames.html" 2>&1 | awk '/^drawn/ { print $1, $2 } /, layout / { l++ } END { print l " layouts" }' | tr '\n' ' ' | sed 's/ $//')"
    printf '%s' "<picture><source type=image/avif srcset=$BR_AT/nothing><source type=image/webp srcset=$BR_AT/new.webp><img src=$BR_AT/nothing></picture>" \
        '<script>onload = () => { var i = document.images[0]; console.log(i.currentSrc.split("/").pop(), i.naturalWidth, i.naturalHeight) }</script>' > "$BR_W/webp.html"
    assert_eq "a WebP picture is chosen where there is one, and a server that is asked for one knows that it may send it" "new.webp 25 85" "$(br_page "$BR_W/webp.html")"
    assert_eq "a server hears what the browser would like to have, but not of Brotli where others can look into it" \
        "text/html,application/xhtml+xml,image/webp,*/*;q=0.8 | gzip, deflate, br
text/html,application/xhtml+xml,image/webp,*/*;q=0.8 | gzip, deflate" \
        "$("$BR_W/browser" --dump $BR_AT/wishes 2>&1 | sed -n 's/.*\(text.html,.*[a-z]\)<.*/\1/p'
        "$BR_W/browser" --dump --proxy 127.0.0.1:$BR_PORT http://other.test/wishes 2>&1 | sed -n 's/.*\(text.html,.*[a-z]\)<.*/\1/p')"
    # to ask for a transform that is not there costs no layout of the page
    printf '%s' '<p>a<p>b<p>c<p>d<p>e<script>for (var p of document.querySelectorAll("p")) { p.style.color = "red"; console.log(getComputedStyle(p).transform) }</script>' > "$BR_W/asked.html"
    assert_eq "questions about styles do not lay the page out again and again" "5 answers, 2 layouts" \
        "$("$BR_W/browser" --verbose --dump "$BR_W/asked.html" 2>&1 | awk '/^console.log: none/ { n++ } /layout/ { l++ } END { print n " answers, " l " layouts" }')"
    assert_eq "what stands in <noscript> is text while scripts run, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-noscript.txt)" "$(br_page tests/browser/pages/js/noscript.html)"
    assert_eq "which options of a menu are chosen, and what scripts do to them, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-menus.txt)" "$(br_page tests/browser/pages/js/menus.html)"
    assert_eq "pieces of HTML go into templates and tables, and sliders have odd limits, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-pieces.txt)" "$(br_page tests/browser/pages/js/pieces.html)"
    assert_eq "what lies on top, and what the mouse meets, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-over.txt)" "$(br_page tests/browser/pages/js/over.html)"
    assert_eq "what properties elements have, and where they stand, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-faces.txt)" "$(br_page tests/browser/pages/js/faces.html)"
    assert_eq "lists of nodes follow what happens to the page, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-lists.txt)" "$(br_page tests/browser/pages/js/lists.html)"
    assert_eq "what scripts do to children, texts and attributes, and what goes wrong, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-changes.txt)" "$(br_page tests/browser/pages/js/changes.html)"
    assert_eq "what MutationObserver, TreeWalker and NodeIterator see of 210 changes, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-grown.txt)" "$(br_page tests/browser/pages/js/grown.html)"
    assert_eq "what somebody hears who watches a page that is being read, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-heard.txt)" "$(br_page tests/browser/pages/js/heard.html)"
    assert_eq "what the observers of sizes and views can be given and say, and when, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-sights.txt)" \
        "$(br_page --page-only --size 1280x720 tests/browser/pages/js/sights.html)"
    assert_eq "what they see of six pages that change and scroll at random, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-views.txt)" \
        "$(br_page --page-only --size 1280x720 tests/browser/pages/js/views.html)"
    # What moves. The clock does not matter: scripts say which time it is for an animation.
    assert_eq "what is between two values of 75 properties, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-motion-values.txt)" "$(br_page tests/browser/pages/js/motion-values.html)"
    assert_eq "what elements have while @keyframes of style sheets run, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-motion-sheets.txt)" "$(br_page tests/browser/pages/js/motion-sheets.html)"
    assert_eq "transitions: when they begin, turn round and end, and what is between, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-motion-changes.txt)" "$(br_page tests/browser/pages/js/motion-changes.html)"
    assert_eq "... and with @starting-style, display and dialogs, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-motion-starts.txt)" "$(br_page tests/browser/pages/js/motion-starts.html)"
    assert_eq "scripts play, pause, turn and seek animations at random, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-motion-calls.txt)" "$(br_page tests/browser/pages/js/motion-calls.html)"
    assert_eq "animate() takes and refuses what Chromium takes and refuses" \
        "$(tr -d '\r' < tests/browser/want/js-motion-given.txt)" "$(br_page tests/browser/pages/js/motion-given.html)"
    assert_eq "scripts change @keyframes, and finished animations are taken away, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-motion-rules.txt)" "$(br_page tests/browser/pages/js/motion-rules.html)"
    assert_eq "names of @keyframes in shadow trees, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-motion-trees.txt)" "$(br_page tests/browser/pages/js/motion-trees.html)"
    assert_eq "events of transitions and animations: which, when and in which order, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-motion-events.txt)" "$(br_page tests/browser/pages/js/motion-events.html)"
    assert_eq "what moves is painted alone, and the page looks as if all of it had been painted" \
        "nearly all painted in parts, 0 not as they should be" "$(br moving tests/browser/pages/moving.html 800)"
    # A page is shown as it is when what ends has ended. Nobody waits for what never ends.
    br_begun=$(date +%s)
    br_entered() {
        "$BR_W/browser" --page-only --size 60x60 --wait 20000 --screenshot "$BR_W/entered.png" "tests/browser/pages/$1.html" >/dev/null 2>&1
        br image "$BR_W/entered.png"
    }
    assert_eq "a picture of a page shows the end of what ends, without waiting for it" "$(br_entered entered)" "$(br_entered entering)"
    assert_eq "... and with scripts when they have heard of it" "$(br_entered entered)" "$(br_entered entering-scripts)"
    assert_eq "... but nobody waits for what never ends" "yes" "$([ $(($(date +%s) - br_begun)) -lt 15 ] && echo yes)"
    assert_eq "each kind of event: what it carries and what it can be made with, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-kinds.txt)" "$(br_page tests/browser/pages/js/kinds.html)"
    assert_eq "events that are sent twice, stopped, cancelled, and window.event, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-twice.txt)" "$(br_page tests/browser/pages/js/twice.html)"
    assert_eq "what JavaScript has got since 2023, and what it keeps for old pages, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-newer.txt)" "$(br_page tests/browser/pages/js/newer.html)"
    assert_eq "what a window has around its page: navigator, performance, matchMedia and more, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-around.txt)" \
        "$(br_page --page-only --size 1280x720 tests/browser/pages/js/around.html)"
    # how deep a call was is up to each browser, and so is what it says of it
    assert_eq "calls that go too deep, and values that are too large, end with an error, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-deep.txt)" "$(br_page tests/browser/pages/js/deep.html | grep -v '^    at ')"
    # each line of endless.txt is a script that never ends by itself
    br_endless() {
        local n=0 line jobs=""
        while IFS= read -r line; do
            n=$((n + 1))
            printf '<body><script>%s</script>\n' "$line" > "$BR_W/endless$n.html"
            br_page --script-limit 300 "$BR_W/endless$n.html" > "$BR_W/endless$n.txt" &
            jobs="$jobs $!"
            [ $((n % 4)) != 0 ] || { wait $jobs; jobs=""; }
        done < <(tr -d '\r' < tests/browser/endless.txt)
        wait $jobs
        cat "$BR_W"/endless*.txt | sort | uniq -c | sed 's/^ *//'
    }
    assert_eq "scripts that never end are stopped, and with them all others of their page" \
        "$(($(wc -l < tests/browser/endless.txt))) Stopped the scripts of this page: one did not end" "$(br_endless)"
    assert_eq "BigInt: every mistake, copies, 1,500 expressions made up at random, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-bigint.txt)" "$(br_page tests/browser/pages/js/bigint.html)"
    assert_eq "JSON.stringify(), as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-json.txt)" "$(br_page tests/browser/pages/js/json.html)"
    assert_eq "crypto.subtle with secret keys: hashes, HMAC, AES, keys from passwords, every mistake, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-cipher.txt)" "$(br_page tests/browser/pages/js/cipher.html)"
    assert_eq "crypto.subtle with pairs of keys: ECDSA, ECDH, RSA, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-pairs.txt)" "$(br_page tests/browser/pages/js/pairs.html)"
    assert_eq "copies of 67 values (structuredClone), and what cannot be copied, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-copies.txt)" "$(br_page tests/browser/pages/js/copies.html)"
    assert_eq "messages through ports, to the window and to all of one name, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-ports.txt)" "$(br_page tests/browser/pages/js/ports.html)"
    assert_eq "streams: 162 cases at random and one of each kind, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-streams.txt)" "$(br_page tests/browser/pages/js/streams.html)"
    assert_eq "Headers, FormData, URLSearchParams, Request and Response: 125 cases at random, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-bodies.txt)" "$(br_page tests/browser/pages/js/bodies.html)"
    assert_eq "the rows and cells of tables, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-tables.txt)" "$(br_page tests/browser/pages/js/tables.html)"
    assert_eq "what is wrong with 700 fields of forms, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-valid.txt)" "$(br_page tests/browser/pages/js/valid.html)"
    assert_eq "what forms hold, their buttons, labels and files, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-forms.txt)" "$(br_page tests/browser/pages/js/forms.html)"
    assert_eq "what selectors say of 80 forms (:valid, :disabled, :checked ...), as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-states.txt)" "$(br_page tests/browser/pages/js/states.html)"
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
    assert_eq "cookieStore: cookies one by one, and who hears of them, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-cookies-kept.txt)" "$(br_page "$BR_AT/page/cookies-kept.html")"
    # the same server as a proxy that plays three sites
    assert_eq "what the scripts of one site get from another, and what the servers hear, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-sites.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/sites.html)"
    assert_eq "fetch: what is sent, what comes back, and what is given up, as in Chromium" "$(tr -d '\r' < tests/browser/want/js-asking.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/asking.html)"
    assert_eq "what is wrong with 282 patterns, sets of characters, 3,000 patterns made up at random, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-patterns.txt)" "$(br_page tests/browser/pages/js/patterns.html)"
    assert_eq "exec, match, replace and split, with regular expressions and with what only looks like one, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-matches.txt)" "$(br_page tests/browser/pages/js/matches.html)"
    assert_eq "capitals of single languages, names of languages, normal forms, which name comes first, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-letters.txt)" "$(br_page tests/browser/pages/js/letters.html)"
    assert_eq "scripts ask what is in the name of a language and what is usual there, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-intl-locale.txt)" "$(br_page tests/browser/pages/js/intl-locale.html)"
    assert_eq "scripts sort texts in the order of a language, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-intl-collate.txt)" "$(br_page tests/browser/pages/js/intl-collate.html)"
    assert_eq "scripts cut texts into characters, words and sentences, also Thai and Japanese, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-intl-segment.txt)" "$(br_page tests/browser/pages/js/intl-segment.html)"
    assert_eq "scripts write durations in 57 languages, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-intl-duration.txt)" "$(br_page tests/browser/pages/js/intl-duration.html)"
    assert_eq "scripts write numbers, prices, lists and names in many languages, and find the form of a word, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-intl-numbers.txt)" "$(br_page tests/browser/pages/js/intl-numbers.html)"
    assert_eq "innerText of 157 small pages and 795 made up at random, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-inner.txt)" "$(br_page tests/browser/pages/js/inner.html)"
    assert_eq "URL, links and location, as in Chromium" "$(tr -d '\r' < tests/browser/want/js-addresses.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/addresses.html)"
    "$BR_W/browser" --proxy 127.0.0.1:$BR_PORT --page-only --size 800x412 --screenshot "$BR_W/icons.png" http://one.test/shown/icons.html >/dev/null 2>&1
    assert_eq "drawings with parts from other files, what reaches out of them, and posters of videos look as in Chromium" "28 parts, 0 differ" \
        "$(br alike "$BR_W/icons.png" tests/browser/shown/icons.png 133 103 1.5)"
    assert_eq "XMLHttpRequest: its events, its answers and its mistakes, as in Chromium" "$(tr -d '\r' < tests/browser/want/js-older.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/older.html)"
    assert_eq "logins that a server asks for (Basic and Digest): who hears them, and when, as in Chromium" "$(tr -d '\r' < tests/browser/want/js-logins.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/logins.html)"
    assert_eq "pictures that scripts load, change, move and copy, and what is heard of them, as in Chromium" "$(tr -d '\r' < tests/browser/want/js-images.txt)" \
        "$(br_page --size 1292x762 --wait 20000 --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/images.html)"
    assert_eq "which file of several is shown (srcset, sizes, picture), and how large, 300 times, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-choose-images.txt)" \
        "$(br_page --size 1292x762 --wait 20000 --proxy 127.0.0.1:$BR_PORT "http://www.example.com/page/choose-images.html?1")"
    assert_eq "which pictures are fetched for a page without scripts" "yes-1 yes-2 yes-3 yes-4 yes-5 yes-6" \
        "$("$BR_W/browser" --no-js --size 1292x762 --dump --proxy 127.0.0.1:$BR_PORT http://www.example.com/heard > /dev/null 2>&1
           "$BR_W/browser" --no-js --size 1292x762 --dump --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/plain-images.html > /dev/null 2>&1
           "$BR_W/browser" --no-js --dump --proxy 127.0.0.1:$BR_PORT http://www.example.com/heard 2>&1 | tr -d '\r' | grep -o 'say/[a-z0-9-]*' | sed 's/say.//' | tr '\n' ' ' | sed 's/ $//')"
    assert_eq "100 media queries and 3,000 made up at random: do they hold, and how are they written, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-media.txt)" "$(br_page --size 1292x762 tests/browser/pages/js/media.html)"
    assert_eq "what forms send, byte for byte, as in Chromium" "$(tr -d '\r' < tests/browser/want/js-sent.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/send/sent.html)"
    assert_eq "pages in six other encodings, their scripts, style sheets, links and forms, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-coded.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/in/Shift_JIS/coded.html)"
    assert_eq "going back and loading again: who asked stays the same" \
        "$(tr -d '\r' < tests/browser/want/js-back.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT "http://www.example.com/say/1?h=Content-Type:%20text/html&b=%3Cscript%20src%3D%22/page/back.js%22%3E%3C/script%3E")"
    assert_eq "what a page's own rules (Content-Security-Policy) keep from it, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-csp.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/csp.html)"
    assert_eq "fonts from this and other sites: what is fetched, how it is asked for, what may be used, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-webfonts-served.txt)" \
        "$(OMG_FONTS=tools/draw/fonts br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/webfonts-served.html)"
    assert_eq "a canvas with pictures of other sites on it cannot be read, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-canvas-foreign.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/canvas-foreign.html)"
    assert_eq "modules: their order, their names, their mistakes, those of other sites, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-modules.txt)" \
        "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/modules.html)"
    assert_eq "22 webs of modules that need each other, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-webs.txt)" "$(br_page tests/browser/pages/js/webs.html)"
    assert_eq "a page that goes to a file goes on with all of its scripts" "one
two loading
classic.js interactive
module
async
DOMContentLoaded interactive
load" "$(br_page --downloads "$BR_W/broken-off" --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/broken-off.html)"
    assert_eq "what let, const and class at the top of a script are to the others, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-tops.txt)" "$(br_page tests/browser/pages/js/tops.html)"
    assert_eq "handlers in attributes and properties, their turn among listeners, signals, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-handlers.txt)" "$(br_page tests/browser/pages/js/handlers.html)"
    assert_eq "what a page hears of its style sheets, as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-arrive.txt)" "$(br_page "$BR_AT/page/arrive.html")"
    assert_eq "a page that is read while its scripts run, document.write(), as in Chromium" \
        "$(tr -d '\r' < tests/browser/want/js-read.txt)" "$(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/read.html)"
    assert_eq "pages that send the reader on and on are followed five times" "0 1 2 3 4 5" \
        "$(echo $(br_page --proxy 127.0.0.1:$BR_PORT http://www.example.com/page/led.html))"
    assert_eq "a page saved by another browser has its style sheets and scripts, whatever they are called, and nothing else" \
        "a script beside the page
rgb(1, 2, 3) rgb(0, 0, 0)" "$(br_page tests/browser/pages/js/saved.html)"
    if [ -z "$OMG_WINDOWS" ]; then
        # a link can be called a.css and lead to anything that the user has
        mkdir -p "$BR_W/linked/page_files" && echo 'p { color: rgb(1, 1, 1) }' | tee "$BR_W/linked/notes.txt" > "$BR_W/linked/real.css"
        ln -s notes.txt "$BR_W/linked/a.css"; ln -s real.css "$BR_W/linked/b.css"; ln -s ../notes.txt "$BR_W/linked/page_files/css"
        for br_c in a.css page_files/css b.css; do
            echo "<link rel=stylesheet href=$br_c><p>x<script>console.log(getComputedStyle(document.querySelector('p')).color)</script>" > "$BR_W/linked/page.html"
            br_page "$BR_W/linked/page.html"
        done > "$BR_W/linked/said"
        assert_eq "... nor what a link leads to that has another name" "rgb(0, 0, 0)
rgb(0, 0, 0)
rgb(1, 1, 1)" "$(cat "$BR_W/linked/said")"
    fi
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
$(tr -d '\r' < tests/browser/want/js-webs.txt)
$(tr -d '\r' < tests/browser/want/js-handlers.txt)
$(tr -d '\r' < tests/browser/want/js-net.txt)" \
        "$(br_page --collect-always tests/browser/pages/js/dom.html)
$(br_page --collect-always tests/browser/pages/js/events.html)
$(br_page --collect-always tests/browser/pages/js/webs.html)
$(br_page --collect-always tests/browser/pages/js/handlers.html)
$(br_page --collect-always "$BR_AT/page/net.html")"
    assert_eq "with --no-js the scripts of a page do not run" "" \
        "$("$BR_W/browser" --no-js --console --dump tests/browser/pages/js/dom.html 2>&1 | tr -d '\r' | sed '/^<!DOCTYPE/,$d;/^<html>/,$d')"

    section "Browser: what it remembers"
    source tests/browser/memory.sh

    section "Browser: files that it saves, and windows"
    source tests/browser/saving.sh

    section "Browser: pages in frames"
    source tests/browser/frames.sh

    section "Browser: pages that lie to it"
    source tests/browser/lies.sh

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
        "failed: the secure connection to 127.0.0.1 failed: the server refused: we have no version or cipher in common that it takes for safe" rsa \
        -tls1_2 -cipher AES128-GCM-SHA256
    br_tls "a server with only TLS 1.1 is refused" \
        "failed: the secure connection to 127.0.0.1 failed: the server refused: we have no version or cipher in common that it takes for safe" rsa \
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

    # The proxy answers in the place of the server, before anything is encrypted.
    for br_c in curl wget; do "$OMG_NATIVE" --build tools/unix/$br_c.omg "$BR_W/$br_c" >/dev/null 2>&1; done
    br_way() {
        br_bank "https://bank.test$1" | tr '\n' ' '
        echo
        "$BR_W/curl" -sS -x 127.0.0.1:$BR_PORT --cacert "$BR_W/bank.pem" "https://bank.test$1/account" 2>&1; echo " $?"
        https_proxy=http://127.0.0.1:$BR_PORT "$BR_W/wget" -t 1 -qO- --ca-certificate "$BR_W/bank.pem" "https://bank.test$1/account" 2>&1; echo " $?"
    }
    assert_eq "the browser, curl and wget get through a proxy to a server" "safe 
safe 0
safe 0" "$(br_way "")"
    assert_eq "... and believe nothing that the proxy itself says in its name" "" "$(br_way :444 | grep -E 'forged|safe| 0$')"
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
        "failed: the secure connection to 127.0.0.1 failed: its certificate was issued by localhost, which this computer does not know" \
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
