# tests/browser/authority.sh: sourced by tests/browser.sh
#
# A certificate authority for an hour, made with openssl in $BR_W: "top",
# an issuer under it, certificates for 127.0.0.1 of all kinds, the lists of
# revoked ones, and answers (OCSP) about three. The lists are served by
# tests/browser/server.omg at $BR_AT/lists/.

# `br_cert_by ISSUER NAME SERIAL EXTENSIONS COMMON-NAME`: a key and a certificate.
br_cert_by() {
    openssl req -new -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes \
        -keyout "$BR_W/$2.key" -subj "/CN=$5" -out "$BR_W/$2.csr" >/dev/null 2>&1
    printf '%b\n' "$4" > "$BR_W/$2.ext"
    if [ "$1" = "$2" ]; then
        openssl x509 -req -in "$BR_W/$2.csr" -signkey "$BR_W/$2.key" -set_serial "0x$3" \
            -days 2 -extfile "$BR_W/$2.ext" -out "$BR_W/$2.pem" >/dev/null 2>&1
    else
        openssl x509 -req -in "$BR_W/$2.csr" -CA "$BR_W/$1.pem" -CAkey "$BR_W/$1.key" -set_serial "0x$3" \
            -days 2 -extfile "$BR_W/$2.ext" -out "$BR_W/$2.pem" >/dev/null 2>&1
    fi
}

# `br_list ISSUER SERIAL...`: the issuer's list, with these numbers on it.
# It says that it is the one at the address $br_place, when that is set.
br_place=""
br_list() {
    local by="$1" n now
    shift
    now=$(date -u +%y%m%d%H%M%SZ)
    : > "$BR_W/$by.index"
    for n in "$@"; do
        printf 'R\t991231235959Z\t%s\t%s\tunknown\t/CN=%s\n' "$now" "$n" "$n" >> "$BR_W/$by.index"
    done
    printf '[ca]\ndefault_ca=d\n[d]\ndatabase=%s\ndefault_md=sha256\ncrl_extensions=x\n[x]\nauthorityKeyIdentifier=keyid\nissuingDistributionPoint=critical,@p\n[p]\nfullname=URI:%s\n' \
        "$BR_W/$by.index" "$BR_AT/lists/${br_place:-$by.crl}" > "$BR_W/$by.cnf"
    openssl ca -gencrl -config "$BR_W/$by.cnf" -keyfile "$BR_W/$by.key" -cert "$BR_W/$by.pem" \
        -crldays 2 -out "$BR_W/$by.list" >/dev/null 2>&1
    openssl crl -in "$BR_W/$by.list" -outform DER -out "$BR_W/lists/$by.crl" >/dev/null 2>&1
}

# `br_answer NAME`: what the issuer says about certificate NAME.
br_answer() {
    openssl ocsp -index "$BR_W/issuer.index" -CA "$BR_W/issuer.pem" -rsigner "$BR_W/issuer.pem" \
        -rkey "$BR_W/issuer.key" -issuer "$BR_W/issuer.pem" -cert "$BR_W/$1.pem" -ndays 2 \
        -respout "$BR_W/$1.answer" >/dev/null 2>&1
}

br_ca='basicConstraints=critical,CA:TRUE\nkeyUsage=critical,keyCertSign,cRLSign'
br_cert_by top top 0A "$br_ca" "OMG Top"
br_cert_by top issuer 01 "$br_ca\ncrlDistributionPoints=URI:$BR_AT/lists/top.crl" "OMG Issuer"
br_n=10
for br_c in fine gone must dead missing endless headers slow moved; do
    br_x="subjectAltName=IP:127.0.0.1"
    case $br_c in
        fine | gone) br_x="$br_x\ncrlDistributionPoints=URI:$BR_AT/lists/issuer.crl" ;;
        must) br_x="$br_x\ntlsfeature=status_request" ;;
        dead) br_x="$br_x\ncrlDistributionPoints=URI:http://127.0.0.1:19970/dead.crl" ;;
        missing) br_x="$br_x\ncrlDistributionPoints=URI:$BR_AT/lists/missing.crl" ;;
        *) br_x="$br_x\ncrlDistributionPoints=URI:$BR_AT/lists/$br_c" ;;
    esac
    br_cert_by issuer $br_c $br_n "$br_x" $br_c
    br_n=$((br_n + 1))
done
br_list top
br_place=moved
br_list issuer 18
mv "$BR_W/lists/issuer.crl" "$BR_W/lists/new-place.crl"
br_place=""
br_list issuer 11 77
# for the answers: what the issuer has given out and not taken back
for br_n in 10 12; do
    printf 'V\t991231235959Z\t\t%s\tunknown\t/CN=%s\n' $br_n $br_n >> "$BR_W/issuer.index"
done
for br_c in fine gone must; do
    br_answer $br_c
done
