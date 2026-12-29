#!/usr/bin/env python3
"""All kinds of keys and ciphers (tools/pgp, tools/lib/envelope.omg), against GnuPG and openssl.

    ciphers.py pgp|smime PROGRAM FOLDER

PROGRAM is tests/mail/ciphers.omg, built. What GnuPG (pgp) or openssl (smime) writes has to be read by it, and
they have to read what it writes. All keys are made here, and live only in FOLDER.
"""

import os
import random
import shutil
import subprocess
import sys

kind, program, folder = sys.argv[1], os.path.abspath(sys.argv[2]), os.path.abspath(sys.argv[3])
for name in ("keys", "theirs", "ours"):
    os.makedirs(os.path.join(folder, name), exist_ok=True)
os.chdir(folder)
text = b"Content-Type: text/plain\r\n\r\nGr\xc3\xbc\xc3\x9fe\r\n" + bytes(random.randrange(256) for _ in range(3000)) + b"one line\r\n" * 800
open("text", "wb").write(text)
right = wrong = 0


def check(name, is_so):
    global right, wrong
    if is_so:
        right += 1
    else:
        wrong += 1
        print(f"wrong: {name}")


def run(*command, data=None, ok=True):
    p = subprocess.run(command, input=data, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=100)
    if ok and p.returncode != 0:
        sys.exit(f"{' '.join(command)}: {p.stderr.decode(errors='replace')}")
    return p


def ours(what):
    global right, wrong
    out = run(program, kind, what, folder).stdout.decode()
    *lines, last = out.strip().split("\n")
    for line in lines:
        print(line)
    right += int(last.split()[0])
    wrong += int(last.split()[2])


def pgp():
    home = os.path.join(folder, "home")
    os.makedirs(home, mode=0o700)
    # it works out for a tenth of a second how long it can work at each password
    open(os.path.join(home, "gpg-agent.conf"), "w").write("s2k-count 65536\n")
    base = ["gpg", "--homedir", home, "--batch", "--quiet", "--yes", "--no-tty", "--pinentry-mode", "loopback", "--passphrase", "engine", "--trust-model", "always"]

    def gpg(*more, **with_):
        return run(*base, *more, **with_)

    # the last one signs with a part of its own
    kinds = {
        "ed": ["ed25519", "cert,sign", "cv25519", "encr"], "rsa2": ["rsa2048", "cert,sign", "rsa2048", "encr"], "rsa3": ["rsa3072", "cert,sign", "rsa3072", "encr"], "p256": ["nistp256", "cert,sign", "nistp256", "encr"],
        "p384": ["nistp384", "cert,sign", "nistp384", "encr"], "p521": ["nistp521", "cert,sign", "nistp521", "encr"], "sub": ["ed25519", "cert", "cv25519", "encr", "ed25519", "sign"],
    }
    def made(name, algo, use, subs):
        gpg("--quick-gen-key", f"Key {name} <{name}@example.org>", algo, use, "2y" if name == "rsa2" else "0")
        listed = gpg("--with-colons", "--list-keys", f"{name}@example.org").stdout.decode()
        number = [line.split(":")[9] for line in listed.split("\n") if line.startswith("fpr")][0]
        steps = [gpg("--quick-add-key", number, subs[i], subs[i + 1], "0", ok=False) for i in range(0, len(subs), 2)]
        steps.append(gpg("--armor", "--output", f"keys/{name}.sec", "--export-secret-keys", number, ok=False))
        return number, "".join(p.stderr.decode() or "failed" for p in steps if p.returncode != 0)

    for name, (algo, use, *subs) in kinds.items():
        # One of some hundred keys that GnuPG makes cannot be read by itself: it folds the blanks in a nonce that looks
        # like text when it keeps the key (_salt in tools/pgp/keys.omg). Then it has to make another one.
        for _ in range(5):
            number, said = made(name, algo, use, subs)
            if "Corrupted protection" not in said and "Bad passphrase" not in said:
                break
            gpg("--delete-secret-and-public-key", number)
            run("gpgconf", "--homedir", home, "--kill", "gpg-agent", ok=False)
        if said != "":
            sys.exit(f"no key {name}: {said}")
        gpg("--armor" if name != "p256" else "--no-armor", "--output", f"keys/{name}.pub", "--export", number)
    ways = [
        ("plain", ["--compress-algo", "none"]), ("zip", ["--compress-algo", "zip"]), ("zlib", ["--compress-algo", "zlib"]), ("bzip2", ["--compress-algo", "bzip2"]), ("aes", ["--cipher-algo", "AES"]), ("aes192", ["--cipher-algo", "AES192"]),
        ("hidden", ["--throw-keyids"]), ("armor", ["--armor"]),
    ]
    for i, name in enumerate(kinds):
        for way, words in ways if name in ("ed", "rsa2") else ways[i % 4: i % 4 + 2]:
            gpg(*words, "--output", f"theirs/{name}-{way}.gpg", "-r", f"{name}@example.org", "--encrypt", "text")
        for digest in {"p384": ["SHA384", "SHA512"], "p521": ["SHA512"]}.get(name, ["SHA256", "SHA512"]):
            gpg("--digest-algo", digest, "--output", f"theirs/{name}-signed{digest}.gpg", "-r", f"{name}@example.org", "-u", f"{name}@example.org", "--sign", "--encrypt", "text")
            gpg("--digest-algo", digest, "--output", f"theirs/{name}-{digest}.sig", "-u", f"{name}@example.org", "--detach-sign", "text")
    ours("make")
    ours("read")
    for name in kinds:
        for what in (f"{name}.gpg", f"{name}-signed.gpg"):
            p = gpg("--status-fd", "2", "--decrypt", f"ours/{what}", ok=False)
            check(f"GnuPG reads {what}: {p.stderr.decode()}", p.returncode == 0 and p.stdout == text and (b"GOODSIG" in p.stderr) == ("signed" in what))
        p = gpg("--status-fd", "2", "--verify", f"ours/{name}.sig", "text", ok=False)
        check(f"GnuPG checks {name}.sig", p.returncode == 0 and b"GOODSIG" in p.stderr)
    p = gpg("--decrypt", "ours/all.gpg", ok=False)
    check("GnuPG reads what is for all", p.stdout == text)
    for file, whom in (("ada.sec", "ada@example.org"), ("ada.pub", "office@example.org"), ("office.pub", "office@example.org")):
        p = gpg("--import", f"ours/{file}", ok=False)
        check(f"GnuPG takes {file}: {p.stderr.decode()}", p.returncode == 0 and whom.encode() in gpg("--list-keys").stdout)
    # GnuPG 2.4.8 with libgcrypt 1.12.0 (Ubuntu 26.04) now and then takes a Curve25519 key that it reads for the
    # first time for a wrong one ("Point 'G' does not belong to curve 'E'!" in the agent's log) and says "Bad
    # passphrase", also to keys that it has made and exported itself. It stays so until the agent is another one.
    for _ in range(10):
        p = gpg("--status-fd", "2", "--decrypt", "ours/ada.gpg", ok=False)
        if b"Bad passphrase" not in p.stderr:
            break
        run("gpgconf", "--homedir", home, "--kill", "gpg-agent", ok=False)
    check(f"and reads with it: {p.stderr.decode(errors='replace')[-600:]}", p.stdout == text and b"GOODSIG" in p.stderr)
    gpg("--output", "back", "-r", "office@example.org", "--encrypt", "text")
    check("and writes to it", gpg("--decrypt", "back").stdout == text)
    run("gpgconf", "--homedir", home, "--kill", "gpg-agent", ok=False)
    shutil.rmtree(home, ignore_errors=True)


def smime():
    makes = {"rsa2048": ["RSA", "rsa_keygen_bits:2048"], "rsa3072": ["RSA", "rsa_keygen_bits:3072"], "p256": ["EC", "ec_paramgen_curve:P-256"], "p384": ["EC", "ec_paramgen_curve:P-384"], "p521": ["EC", "ec_paramgen_curve:P-521"]}
    for name, (algo, option) in makes.items():
        run("openssl", "genpkey", "-algorithm", algo, "-pkeyopt", option, "-out", f"{name}.key")
        run("openssl", "req", "-x509", "-new", "-key", f"{name}.key", "-subj", f"/CN={name}", "-days", "30", "-out", f"{name}.crt")
        run("openssl", "pkcs12", "-export", "-inkey", f"{name}.key", "-in", f"{name}.crt", "-passout", "pass:engine", "-out", f"keys/{name}.p12")
    ciphers = ["-aes128", "-aes-192-cbc", "-aes256", "-des3", "-aes-128-gcm", "-aes-256-gcm"]
    ways = {name: [(c.strip("-"), [c]) for c in ciphers] + [("stream", ["-aes256", "-stream"]), ("keyid", ["-aes256", "-keyid"])] for name in makes}

    def encrypt(file, words, whom, more):
        p = run("openssl", "cms", "-encrypt", "-binary", "-in", "text", "-outform", "DER", "-out", f"theirs/{file}.der", *words, *sum((["-recip", f"{n}.crt", *more] for n in whom), []), ok=False)
        # older ones do not know all of it
        if p.returncode != 0:
            if os.path.exists(f"theirs/{file}.der"):
                os.remove(f"theirs/{file}.der")
            print(f"openssl cannot make {file}", file=sys.stderr)

    for name, list_ in ways.items():
        for way, words in list_:
            # openssl then wraps the key with 3DES, too, which nobody else does and tools/lib/envelope.omg does not know
            if way == "des3" and not name.startswith("rsa"):
                continue
            encrypt(f"{name}-{way}", words, [name], [])
        if name.startswith("rsa"):
            for digest in ("sha1", "sha256", "sha512"):
                encrypt(f"{name}-oaep-{digest}", ["-aes256"], [name], ["-keyopt", "rsa_padding_mode:oaep", "-keyopt", f"rsa_oaep_md:{digest}"])
        else:
            for digest in ("sha1", "sha256", "sha384", "sha512"):
                encrypt(f"{name}-{digest}", ["-aes256"], [name], ["-keyopt", f"ecdh_kdf_md:{digest}"])
    encrypt("all-mix", ["-aes256"], list(makes), [])
    ours("make")
    ours("read")
    for file in sorted(os.listdir("ours")):
        for name in makes if file.startswith("all") else [file.split("-")[0]]:
            p = run("openssl", "cms", "-decrypt", "-binary", "-inform", "DER", "-in", f"ours/{file}", "-inkey", f"{name}.key", "-recip", f"{name}.crt", ok=False)
            check(f"openssl reads {file} with {name}: {p.stderr.decode()}", p.stdout == text)


{"pgp": pgp, "smime": smime}[kind]()
print(f"{right} right, {wrong} wrong")
