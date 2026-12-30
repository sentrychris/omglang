#!/bin/bash
# Makes the certificates of tests/tls, good for a hundred years. They are for tests: everybody has
# their keys. site.test has one of each kind of key, other.test is a second name of a server, visitor
# is a client, and stranger is one whose authority nobody knows.
set -e
cd "$(dirname "$0")"
new() { # <file> <subject> <authority> <extensions> <kind of key ...>
    local file=$1 subject=$2 by=$3 more=$4
    shift 4
    openssl genpkey -out "$file.key" "$@" 2>/dev/null
    openssl req -new -key "$file.key" -out "$file.csr" -subj "$subject"
    printf '%b' "$more" > "$file.ext"
    if [ "$by" = "$file" ]; then
        openssl x509 -req -in "$file.csr" -key "$file.key" -days 36500 -extfile "$file.ext" -out "$file.pem" 2>/dev/null
    else
        openssl x509 -req -in "$file.csr" -CA "$by.pem" -CAkey "$by.key" -set_serial "0x$(openssl rand -hex 8)" -days 36500 -extfile "$file.ext" -out "$file.pem" 2>/dev/null
    fi
    rm "$file.csr" "$file.ext"
}
CA='basicConstraints=critical,CA:TRUE\nkeyUsage=critical,keyCertSign,cRLSign\n'
SERVER='subjectAltName=DNS:site.test,IP:127.0.0.1\nextendedKeyUsage=serverAuth\nkeyUsage=digitalSignature\nbasicConstraints=CA:FALSE\n'
VISITOR='subjectAltName=DNS:visitor.test\nextendedKeyUsage=clientAuth\nkeyUsage=digitalSignature\nbasicConstraints=CA:FALSE\n'
EC="-algorithm EC -pkeyopt ec_paramgen_curve"
new ca "/CN=Test Authority" ca "$CA" $EC:P-256
new unknown "/CN=Unknown Authority" unknown "$CA" $EC:P-256
new p256 /CN=site.test ca "$SERVER" $EC:P-256
new p384 /CN=site.test ca "$SERVER" $EC:P-384
new p521 /CN=site.test ca "$SERVER" $EC:P-521
new rsa /CN=site.test ca "$SERVER" -algorithm RSA -pkeyopt rsa_keygen_bits:2048
new ed /CN=site.test ca "$SERVER" -algorithm ED25519
new other /CN=other.test ca "${SERVER/site.test,IP:127.0.0.1/other.test}" $EC:P-256
new visitor /CN=visitor ca "$VISITOR" $EC:P-256
new visitor-rsa /CN=visitor ca "$VISITOR" -algorithm RSA -pkeyopt rsa_keygen_bits:2048
new stranger /CN=stranger unknown "$VISITOR" $EC:P-256
rm ca.key unknown.key
