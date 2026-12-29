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
