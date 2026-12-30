# std/keys and std/jwt beside OpenSSL, as Node.js has it: new keys in every form, signatures and tokens, in both
# directions. Sourced by tests/library.sh.

if command -v node >/dev/null 2>&1; then
    cat > "$TMPDIR_TEST/keys.js" <<'JS'
const crypto = require('crypto'), fs = require('fs');
const [, , what, folder, count] = process.argv;
const random = n => crypto.randomInt(n), pick = list => list[random(list.length)];
const b64 = b => Buffer.from(b).toString('base64url');
const CURVES = { p256: 'prime256v1', p384: 'secp384r1', p521: 'secp521r1' };
const NAMES = { p256: 'ES256', p384: 'ES384', p521: 'ES512', ed25519: 'EdDSA' };
// How crypto.sign and crypto.verify are told the same as our options.
const ways = (kind, key, o) => kind === 'rsa' ? (o.padding === 'pss' ? { key, padding: crypto.constants.RSA_PKCS1_PSS_PADDING, saltLength: o.salt_size ?? Number(o.hash.slice(3)) / 8 }
    : { key, padding: crypto.constants.RSA_PKCS1_PADDING }) : { key, dsaEncoding: o.form === 'plain' ? 'ieee-p1363' : 'der' };
const tokenWay = (kind, name) => kind === 'rsa' ? { padding: name[0] === 'P' ? 'pss' : 'pkcs1', hash: 'sha' + name.slice(2) } : kind === 'ed25519' ? {} : { form: 'plain', hash: 'sha' + { ES256: 256, ES384: 384, ES512: 512 }[name] };
const file = `${folder}/keys.json`;

if (what === 'make') {
    const rsa = [2048, 2056, 3072].map(modulusLength => crypto.generateKeyPairSync('rsa', { modulusLength, publicExponent: pick([3, 65537]) }));
    const out = [];
    for (let i = 0; i < Number(count); i++) {
        const kind = pick(['rsa', 'p256', 'p384', 'p521', 'ed25519', 'x25519']);
        const pair = kind === 'rsa' ? pick(rsa) : kind in CURVES ? crypto.generateKeyPairSync('ec', { namedCurve: CURVES[kind] }) : crypto.generateKeyPairSync(kind);
        const one = { kind, password: null };
        const form = pick(['pkcs8', 'jwk', 'older', ...(i % 10 ? [] : ['locked'])]);
        if (form === 'jwk') one.secret = pair.privateKey.export({ format: 'jwk' });
        else if (form === 'locked') {
            one.password = b64(crypto.randomBytes(random(20) + 1));
            one.secret = pair.privateKey.export({ format: 'pem', type: 'pkcs8', cipher: pick(['aes-128-cbc', 'aes-192-cbc', 'aes-256-cbc']), passphrase: one.password });
        } else one.secret = pair.privateKey.export({ format: 'pem', type: form === 'older' && kind === 'rsa' ? 'pkcs1' : form === 'older' && kind in CURVES ? 'sec1' : 'pkcs8' });
        one.public = random(2) ? pair.publicKey.export({ format: 'jwk' }) : pair.publicKey.export({ format: 'pem', type: kind === 'rsa' && random(2) ? 'pkcs1' : 'spki' });
        const message = crypto.randomBytes(random(300));
        one.message = b64(message);
        if (kind === 'x25519' || (kind in CURVES && !random(4))) {
            const other = kind === 'x25519' ? crypto.generateKeyPairSync('x25519') : crypto.generateKeyPairSync('ec', { namedCurve: CURVES[kind] });
            one.other = other.publicKey.export({ format: 'jwk' });
            one.agreed = b64(crypto.diffieHellman({ privateKey: pair.privateKey, publicKey: other.publicKey }));
        }
        if (kind !== 'x25519') {
            const hash = pick(['sha256', 'sha384', 'sha512']);
            one.options = kind === 'ed25519' ? {} : kind === 'rsa' ? { padding: pick(['pss', 'pkcs1']), hash } : { form: pick(['der', 'plain']), hash };
            if (one.options.padding === 'pss' && random(2)) one.options.salt_size = random(150);
            one.signature = b64(crypto.sign(one.options.hash ?? null, message, ways(kind, pair.privateKey, one.options)));
            one.algorithm = kind === 'rsa' ? pick(['RS256', 'RS384', 'RS512', 'PS256', 'PS384', 'PS512']) : NAMES[kind];
            one.claims = { sub: b64(crypto.randomBytes(random(30))), n: random(1e9) / 8, exp: 4102444800 + random(1e6), 'ä"☕\\': [null, true, { a: '\n\u0001' }] };
            const text = b64(JSON.stringify({ typ: 'JWT', alg: one.algorithm })) + '.' + b64(JSON.stringify(one.claims));
            const way = tokenWay(kind, one.algorithm);
            one.token = text + '.' + b64(crypto.sign(way.hash ?? null, text, ways(kind, pair.privateKey, way)));
        }
        out.push(one);
    }
    fs.writeFileSync(file, JSON.stringify(out));
} else {
    const all = JSON.parse(fs.readFileSync(file)), theirs = JSON.parse(fs.readFileSync(`${folder}/answers.json`));
    let wrong = 0;
    const same = (i, what, good) => { if (!good && ++wrong < 6) console.log(i, all[i].kind, what, JSON.stringify(all[i].options)); };
    const read = (source, make, password) => make(typeof source === 'string' ? { key: source, format: 'pem', passphrase: password } : { key: source, format: 'jwk' });
    all.forEach((one, i) => {
        const a = theirs[i];
        same(i, 'what OMG found: ' + a.wrong, a.wrong === '');
        if (a.wrong) return;
        const secret = read(one.secret, crypto.createPrivateKey, one.password ?? undefined), pub = crypto.createPublicKey(secret);
        same(i, 'the public key that OMG wrote', read(a.public, crypto.createPublicKey).equals(pub));
        same(i, 'the secret key that OMG wrote', read(a.secret, crypto.createPrivateKey, 'ada').equals(secret));
        if (one.kind === 'x25519') return;
        same(i, 'the signature that OMG made', crypto.verify(one.options.hash ?? null, Buffer.from(one.message, 'base64url'), ways(one.kind, pub, one.options), Buffer.from(a.signature, 'base64url')));
        const [head, middle, signature] = a.token.split('.'), way = tokenWay(one.kind, one.algorithm);
        same(i, 'the token that OMG made', crypto.verify(way.hash ?? null, `${head}.${middle}`, ways(one.kind, pub, way), Buffer.from(signature, 'base64url'))
            && JSON.stringify(JSON.parse(Buffer.from(middle, 'base64url'))) === JSON.stringify(one.claims) && JSON.parse(Buffer.from(head, 'base64url')).alg === one.algorithm);
    });
    console.log(`${all.length} compared, ${wrong} wrong`);
}
JS
    cat > "$TMPDIR_TEST/keys.omg" <<'OMG'
import "std/bytes" as bytes
import "std/json" as json
import "std/jwt" as jwt
import "std/keys" as keys

proc plain(text) { return to_bytes(bytes.base64_decode(text, {url: true})) }
proc code(b) { return bytes.base64_encode(b, {url: true}) }
proc answer(one, i): Dict {
    alloc mine := keys.read_secret(one.secret, {password: one.password})
    alloc theirs := keys.read_public(one.public)
    alloc message := plain(one.message)
    alloc wrong := []
    if [mine.kind, theirs.kind] != [one.kind, one.kind] { append(wrong, "the kind") }
    if mine.public().to_jwk() != theirs.to_jwk() { append(wrong, "the public half") }
    alloc out := {public: i % 2 == 0 ? theirs.to_pem() : theirs.to_jwk(), secret: i % 3 == 0 ? mine.to_jwk() : mine.to_pem(i % 20 == 1 ? "ada" : none)}
    if has_key(one, "other") and mine.agree(keys.read_public(one.other)) != plain(one.agreed) { append(wrong, "agreeing") }
    if one.kind != "x25519" {
        if not theirs.verify(message, plain(one.signature), one.options) { append(wrong, "the signature") }
        alloc other := plain(one.signature)
        other[i % length(other)] := other[i % length(other)] ^ (1 << i % 8)
        if theirs.verify(message, other, one.options) { append(wrong, "a signature that was changed") }
        if jwt.check(one.token, theirs, {algorithms: [one.algorithm]}) != one.claims { append(wrong, "the token") }
        out.signature := code(mine.sign(message, one.options))
        out.token := jwt.sign(one.claims, mine, {algorithm: one.algorithm})
    }
    out.wrong := list_join(wrong, ", ")
    return out
}
alloc all := []
for i, one in json.parse(read_file(args[1] + "/keys.json")) {
    try { append(all, answer(one, i)) } except e { append(all, {wrong: e}) }
}
alloc h := file_open(args[1] + "/answers.json", "w")
file_write(h, json.stringify(all))
file_close(h)
OMG
    keys_count="${KEYS_CASES:-300}"
    keys_said=$(node "$TMPDIR_TEST/keys.js" make "$TMPDIR_TEST" "$keys_count" 2>&1 && "$OMG_NATIVE" "$TMPDIR_TEST/keys.omg" "$TMPDIR_TEST" 2>&1 &&
        node "$TMPDIR_TEST/keys.js" check "$TMPDIR_TEST" 2>&1 | tr -d '\r')
    if [ "$keys_said" = "$keys_count compared, 0 wrong" ]; then
        pass "std/keys and std/jwt are as OpenSSL has it"
    else
        fail "std/keys and std/jwt are as OpenSSL has it" "$keys_said"
    fi
fi
