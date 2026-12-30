# std/crypto against Python's hashlib, hmac and zlib, with random keys, data and pieces.
# Sourced by tests/library.sh.

if command -v python3 >/dev/null 2>&1; then
    cat > "$TMPDIR_TEST/digests.py" <<'PY'
import base64, hashlib, hmac, random, sys, zlib
r = random.Random(63)
b = lambda x: base64.b64encode(x).decode()
for _ in range(int(sys.argv[1])):
    name = r.choice(["md5", "sha1", "sha224", "sha256", "sha384", "sha512"])
    data = r.randbytes(r.choice([r.randrange(300), r.randrange(300), r.randrange(20000)]))
    key = r.randbytes(r.choice([0, 16, 64, 65, 128, 129, r.randrange(300)]))
    turns, count = r.randint(1, 5), r.randint(1, 200)
    print(name, b(data), b(key), turns, count, hashlib.new(name, data).hexdigest(), hmac.new(key, data, name).hexdigest(),
          hashlib.pbkdf2_hmac(name, key, data[:50], turns, count).hex(), zlib.crc32(data), sep="|")
PY
    cat > "$TMPDIR_TEST/digests.omg" <<'OMG'
import "std/bytes" as bytes
import "std/crypto" as crypto
import "std/str" as str
alloc wrong := 0
alloc count := 0
for line in str.split(str.trim(read_file(args[1])), "\n") {
    alloc [name, data_, key_, turns, size, digest, mac, derived, sum] := str.split(str.trim(line), "|")
    alloc data := bytes.base64_decode(data_)
    alloc key := bytes.base64_decode(key_)
    alloc d := crypto.Digest(name)
    alloc m := crypto.Digest(name, {key: key})
    alloc s := 0
    alloc at := 0
    loop at < length(data) {
        alloc to := at + 1 + random_bytes(1)[0] * 9
        if to > length(data) { to := length(data) }
        d.add(data, at, to)
        m.add(data[at:to])
        s := crypto.crc32(data[at:to], s)
        at := to
    }
    count += 1
    if [d.end_hex(), m.end_hex(), "" + s] != [digest, mac, sum] or crypto.hash_hex(name, data) != digest or crypto.hmac_hex(name, key, data) != mac or "" + crypto.crc32(data) != sum or bytes.to_hex(crypto.pbkdf2(name, key, data[:length(data) < 50 ? length(data) : 50], int(turns), int(size))) != derived {
        wrong += 1
        if wrong < 5 { emit [name, length(data), length(key), turns, size] }
    }
}
emit f"{count} compared, {wrong} wrong"
OMG
    crypto_count="${CRYPTO_CASES:-1500}"
    python3 "$TMPDIR_TEST/digests.py" "$crypto_count" > "$TMPDIR_TEST/digests.txt"
    crypto_said=$("$OMG_NATIVE" "$TMPDIR_TEST/digests.omg" "$TMPDIR_TEST/digests.txt" 2>&1 | tr -d '\r')
    if [ "$crypto_said" = "$crypto_count compared, 0 wrong" ]; then
        pass "std/crypto is as Python has it"
    else
        fail "std/crypto is as Python has it" "$crypto_said"
    fi
fi

# Encryption against OpenSSL, as Node.js has it, with random keys, data, extra data and pieces.
if command -v node >/dev/null 2>&1; then
    cat > "$TMPDIR_TEST/ciphers.js" <<'JS'
const crypto = require('crypto');
let seed = 63;
const random = n => { seed = (seed * 48271) % 2147483647; return seed % n; };
const bytes = n => Buffer.from(Array.from({ length: n }, () => random(256)));
const hex = b => b.toString('hex') || '-';
for (let i = 0; i < Number(process.argv[2]); i++) {
    const kind = ['gcm', 'chacha', 'cbc', 'ctr', 'ecb', 'xts'][random(6)];
    const size = random(8) === 0 ? random(9000) : random(300);
    let key = bytes([16, 24, 32][random(3)]), iv = bytes(16), extra = bytes(random(40)), data = bytes(size), out;
    if (kind === 'gcm' || kind === 'chacha') {
        if (kind === 'chacha') key = bytes(32);
        iv = bytes(12);
        const c = crypto.createCipheriv(kind === 'gcm' ? `aes-${8 * key.length}-gcm` : 'chacha20-poly1305', key, iv, { authTagLength: 16 });
        c.setAAD(extra, { plaintextLength: size });
        out = Buffer.concat([c.update(data), c.final(), c.getAuthTag()]);
    } else {
        // OpenSSL has XTS for one block or more, and refuses two keys that are the same.
        if (kind === 'xts') key = bytes([32, 64][random(2)]);
        if (kind !== 'ctr') data = bytes(16 * (1 + (size >> 4)));
        const bits = 8 * key.length / (kind === 'xts' ? 2 : 1);
        const c = crypto.createCipheriv(`aes-${bits}-${kind}`, key, kind === 'ecb' ? null : iv);
        c.setAutoPadding(false);
        out = Buffer.concat([c.update(data), c.final()]);
    }
    console.log([kind, hex(key), hex(iv), hex(extra), hex(data), hex(out)].join(' '));
}
JS
    cat > "$TMPDIR_TEST/ciphers.omg" <<'OMG'
import "std/bytes" as bytes
import "std/crypto" as crypto
import "std/str" as str
alloc wrong := 0
alloc count := 0
# In pieces of random size: whole blocks, but for CTR
proc pieces(c, back, data, any) {
    alloc out := to_bytes([])
    alloc at := 0
    loop at < length(data) {
        alloc some := (1 + random_bytes(1)[0] % 40) * (any ? 1 : 16)
        out := out + (back ? c.decrypt(data[at:at + some]) : c.encrypt(data[at:at + some]))
        at += some
    }
    return out
}
for line in str.split(str.trim(read_file(args[1])), "\n") {
    alloc [kind, key, iv, extra, data, want] := [v == "-" ? "" : v for v in str.split(str.trim(line), " ")]
    [key, iv, extra, data, want] := [to_bytes(bytes.from_hex(v)) for v in [key, iv, extra, data, want]]
    count += 1
    alloc right := false
    if kind == "gcm" or kind == "chacha" {
        alloc c := crypto.Cipher(kind == "gcm" ? "aes-gcm" : "chacha20-poly1305", key)
        right := c.encrypt(iv, data, extra) == want and c.decrypt(iv, want, extra) == data
    } else {
        alloc aes := crypto.Aes(key, kind, kind == "ecb" ? none : iv)
        right := pieces(aes, false, data, kind == "ctr") == want
        if kind != "ecb" { aes.begin(iv) }
        right := right and pieces(aes, true, want, kind == "ctr") == data
    }
    if not right {
        wrong += 1
        if wrong < 5 { emit [kind, length(key), length(extra), length(data)] }
    }
}
emit f"{count} compared, {wrong} wrong"
OMG
    crypto_count="${CRYPTO_CASES:-1500}"
    node "$TMPDIR_TEST/ciphers.js" "$crypto_count" | tr -d '\r' > "$TMPDIR_TEST/ciphers.txt"
    crypto_said=$("$OMG_NATIVE" "$TMPDIR_TEST/ciphers.omg" "$TMPDIR_TEST/ciphers.txt" 2>&1 | tr -d '\r')
    if [ "$crypto_said" = "$crypto_count compared, 0 wrong" ]; then
        pass "std/crypto encrypts as OpenSSL does"
    else
        fail "std/crypto encrypts as OpenSSL does" "$crypto_said"
    fi
fi
