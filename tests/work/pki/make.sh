#!/bin/bash
# The certificate that the tests give the board: for localhost, for a hundred years. The key of the
# authority is thrown away, so nothing else can be made with it.
set -eu
cd "$(dirname "${BASH_SOURCE[0]}")"
place="$(mktemp -d)"
openssl ecparam -name prime256v1 -genkey -noout -out "$place/ca.key"
openssl req -x509 -new -key "$place/ca.key" -days 36500 -subj "/CN=Tests of OMG" -out ca.pem \
    -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign"
openssl ecparam -name prime256v1 -genkey -noout | openssl pkcs8 -topk8 -nocrypt -out site.key
openssl req -new -key site.key -subj "/CN=localhost" -out "$place/site.csr"
printf 'subjectAltName=DNS:localhost\nbasicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=serverAuth\n' > "$place/ext"
openssl x509 -req -in "$place/site.csr" -CA ca.pem -CAkey "$place/ca.key" -CAcreateserial -CAserial "$place/serial" \
    -days 36500 -extfile "$place/ext" -out site.pem
rm "$place/ca.key" "$place/site.csr" "$place/ext" "$place/serial"
rmdir "$place"
