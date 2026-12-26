# keys.sh: a certificate authority and two certificates only for these tests, and WireGuard's keys
cd /tmp/os/tun/vpn; mkdir -p k; cd k
ec() { openssl ecparam -name prime256v1 -genkey -noout -out $1.key 2>/dev/null; }
ec ca; openssl req -x509 -new -key ca.key -subj "/CN=Test CA" -days 3650 -out ca.crt 2>/dev/null
for n in server client; do ec $n; openssl req -new -key $n.key -subj "/CN=$n" -out $n.csr 2>/dev/null
u=clientAuth; [ $n = server ] && u=serverAuth
printf 'basicConstraints=CA:FALSE\nkeyUsage=digitalSignature,keyAgreement\nextendedKeyUsage=%s\n' $u > ext; openssl x509 -req -in $n.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 3650 -extfile ext -out $n.crt 2>/dev/null; done
P=/tmp/os/tun/dl/x/usr/bin; for n in a b; do $P/wg genkey > $n.wg; $P/wg pubkey < $n.wg > $n.pub; done; $P/wg genpsk > psk
