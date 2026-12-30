# std/tar beside GNU tar, with a tree of files in both directions and in all its formats, and beside
# the module tarfile of Python, with random archives.

tar_dir="$TMPDIR_TEST/tar"
mkdir -p "$tar_dir"
cat > "$tar_dir/do.omg" <<'OMG'
;;;omg
import "std/tar" as tar
if args[1] == "pack" { tar.pack(args[2], args[3], {name: "tree"}) } else { emit tar.unpack(args[2], args[3], {trusted: args[1] == "trusted"}) }
OMG

# What is in a folder: kind, rights, seconds, size, where links lead, and the sums of all files.
tar_tree() {
    (cd "$1" && find . \( -type f -printf '%p %y %m %s %T@ %n\n' \) -o \( -type l -printf '%p %l\n' \) -o -printf '%p %y %m %T@\n' \
        | sed 's/\.0000000000//' | LC_ALL=C sort && find . -type f -exec cksum {} + | LC_ALL=C sort)
}

if [ -z "$OMG_WINDOWS" ] && tar --version 2>/dev/null | grep -q 'GNU tar' && find "$tar_dir" -maxdepth 0 -printf '' 2>/dev/null; then
    (
        umask 022
        mkdir -p "$tar_dir/tree/bin" "$tar_dir/tree/empty" "$tar_dir/tree/$(printf 'folder%.0s' 1 2 3 4 5 6 7 8 9 10)/$(printf 'below%.0s' 1 2 3 4 5 6 7 8 9 10)"
        cd "$tar_dir/tree" || exit
        printf 'hello\n' > "a file é ☃.txt"
        : > nothing
        head -c 512 /dev/zero > zeros
        head -c 300000 /dev/urandom > noise
        printf '#!/bin/sh\n' > bin/run && chmod 755 bin/run
        ln -s "../a file é ☃.txt" bin/link
        ln noise bin/noise
        cd folder*/below* || exit
        printf 'deep\n' > "$(printf 'name%.0s' 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30)"
        cd ../.. || exit
        printf 'start' > holes && printf 'middle' | dd of=holes bs=1 seek=3000000 conv=notrunc 2>/dev/null && truncate -s 5000000 holes
        find . -exec touch -h -d '2024-12-25 10:20:30' {} +
    )
    tar_want=$(tar_tree "$tar_dir/tree")
    # A name of 500 bytes does not fit into this format.
    (cd "$tar_dir" && tar -cf theirs.tar --format=ustar --exclude 'namename*' tree)
    "$OMG_NATIVE" "$tar_dir/do.omg" unpack "$tar_dir/theirs.tar" "$tar_dir/out" > /dev/null
    assert_eq "std/tar unpacks what GNU tar packed, ustar" "$(grep -v namename <<< "$tar_want")" "$(tar_tree "$tar_dir/out/tree" 2>&1)"
    for tar_format in oldgnu gnu posix "oldgnu --sparse" "posix --sparse" "posix --sparse --sparse-version=0.0" "posix --sparse --sparse-version=0.1"; do
        rm -rf "$tar_dir/out"
        # shellcheck disable=SC2086
        (cd "$tar_dir" && tar -cf theirs.tar --format=$tar_format tree)
        "$OMG_NATIVE" "$tar_dir/do.omg" unpack "$tar_dir/theirs.tar" "$tar_dir/out" > "$tar_dir/said" 2>&1
        assert_eq "std/tar unpacks what GNU tar packed, $tar_format" "$tar_want" "$(tar_tree "$tar_dir/out/tree" 2>&1; grep -v '^[0-9]*$' "$tar_dir/said")"
    done
    rm -rf "$tar_dir/out"; mkdir "$tar_dir/out"
    "$OMG_NATIVE" "$tar_dir/do.omg" pack "$tar_dir/tree" "$tar_dir/ours.tar"
    assert_eq "GNU tar unpacks what std/tar packed" "$tar_want" "$(tar -xpf "$tar_dir/ours.tar" -C "$tar_dir/out" 2>&1; tar_tree "$tar_dir/out/tree")"
    assert_eq "and finds no difference" "" "$(cd "$tar_dir" && tar -df ours.tar 2>&1)"
else
    echo "  (std/tar beside GNU tar skipped: it is not installed)"
fi

command -v python3 >/dev/null 2>&1 || { echo "  (std/tar beside Python skipped: python3 is not installed)"; return; }

cat > "$tar_dir/archives.py" <<'PY'
# Random archives, and what is in them: a line of JSON for each entry.
import hashlib, io, json, random, sys, tarfile
dice = random.Random(20261229)
T = tarfile
kinds = {T.REGTYPE: "file", T.DIRTYPE: "dir", T.SYMTYPE: "link", T.LNKTYPE: "hard", T.FIFOTYPE: "pipe", T.CHRTYPE: "char", T.BLKTYPE: "block"}
def word(n):
    return "".join(dice.choice("abcdefgh .-_é☃") for _ in range(n)) or "x"
def name():
    return "/".join(word(dice.choice([1, 5, 20, 60, 99, 100, 101, 160])) for _ in range(dice.choice([1, 1, 2, 3, 8])))
said = open(sys.argv[1] + "/want", "w", encoding="utf-8", newline="\n")
for i in range(400):
    form = dice.choice([T.USTAR_FORMAT, T.GNU_FORMAT, T.PAX_FORMAT, T.PAX_FORMAT])
    with T.open(f"{sys.argv[1]}/{i}.tar", "w", format=form, encoding="utf-8") as t:
        for _ in range(dice.randint(1, 8)):
            m = T.TarInfo(name())
            m.type = dice.choice([T.REGTYPE] * 5 + list(kinds))
            m.mode = dice.choice([0o644, 0o755, 0o4755, 0, 0o1777])
            m.mtime = dice.choice([0, 1, 1735084800, 8589934591])
            m.uid, m.gid = dice.choice([0, 1000, 2097151]), dice.choice([0, 100])
            m.uname, m.gname = word(dice.choice([1, 7])), word(3)
            if form != T.USTAR_FORMAT:
                m.mtime = dice.choice([m.mtime, 8589934592, -1])
                m.uid = dice.choice([m.uid, 2097152, 2**31])
            if form == T.PAX_FORMAT:
                m.mtime = dice.choice([m.mtime, 1735084800.25])
                m.uname = word(dice.choice([5, 31, 32, 60]))
            if m.type in (T.SYMTYPE, T.LNKTYPE): m.linkname = name()
            if m.type in (T.CHRTYPE, T.BLKTYPE): m.devmajor, m.devminor = dice.choice([0, 8, 2097151]), dice.randint(0, 255)
            data = dice.randbytes(dice.choice([0, 1, 511, 512, 513, 5000])) if m.type == T.REGTYPE else b""
            m.size = len(data)
            try:
                t.addfile(m, io.BytesIO(data))
            except ValueError:          # too long for the oldest format
                continue
            json.dump([i, m.name, kinds[m.type], m.size, m.mode, int(m.mtime * 1000), m.uid, m.gid, m.uname, m.gname, m.linkname, m.devmajor, m.devminor, hashlib.sha256(data).hexdigest()], said)
            said.write("\n")
PY
cat > "$tar_dir/archives.omg" <<'OMG'
;;;omg
# Says what is in each archive, and writes it again as NUMBER.tar in the second folder.
import "std/bytes" as bytes
import "std/crypto" as crypto
import "std/json" as json
import "std/tar" as tar
for i in 0..400 {
    alloc r := tar.Reader(f"{args[1]}/{i}.tar")
    alloc w := tar.Writer(f"{args[2]}/{i}.tar")
    loop r.next() != none {
        alloc e := r.entry
        alloc data := r.rest()
        emit json.stringify([i, e.name, e.kind, e.size, e.mode, e.mtime, e.uid, e.gid, e.user, e.group, e.to, e.major, e.minor, bytes.to_hex(crypto.sha256(data))])
        w.put(e, data)
    }
    r.close()
    w.close()
}
OMG
cat > "$tar_dir/back.py" <<'PY'
# Are the lines of std/tar those of archives.py, and are they the same again from the archives that
# std/tar wrote? They keep whole seconds.
import hashlib, json, sys, tarfile as T
kinds = {T.REGTYPE: "file", T.DIRTYPE: "dir", T.SYMTYPE: "link", T.LNKTYPE: "hard", T.FIFOTYPE: "pipe", T.CHRTYPE: "char", T.BLKTYPE: "block"}
def compare(want, have, what):
    wrong = [f"{a} | {b}" for a, b in zip(want, have) if a != b]
    print(f"{what}: {len(want) - len(have)} missing, {len(wrong)} wrong", *wrong[:3])
want = [json.loads(line) for line in open(f"{sys.argv[1]}/random/want", encoding="utf-8")]
have = [json.loads(line) for line in open(f"{sys.argv[1]}/have", encoding="utf-8")]
compare(want, have, "read")
have = []
for i in range(400):
    with T.open(f"{sys.argv[1]}/again/{i}.tar", encoding="utf-8") as t:
        for m in t:
            data = t.extractfile(m).read() if m.type == T.REGTYPE else b""
            have.append([i, m.name, kinds[m.type], m.size, m.mode, int(m.mtime * 1000), m.uid, m.gid, m.uname, m.gname, m.linkname, m.devmajor, m.devminor, hashlib.sha256(data).hexdigest()])
for one in want: one[5] = one[5] // 1000 * 1000
compare(want, have, "written")
PY
mkdir -p "$tar_dir/random" "$tar_dir/again"
python3 "$tar_dir/archives.py" "$tar_dir/random"
"$OMG_NATIVE" "$tar_dir/archives.omg" "$tar_dir/random" "$tar_dir/again" 2>&1 | tr -d '\r' > "$tar_dir/have"
assert_eq "std/tar reads what Python wrote, and Python what std/tar wrote" "read: 0 missing, 0 wrong
written: 0 missing, 0 wrong" "$(python3 "$tar_dir/back.py" "$tar_dir" 2>&1 | tr -d '\r' | tail -n 5)"
