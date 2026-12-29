"""Mails that are signed or encrypted (tools/mail/lib/vault.omg, sealed.omg), against openssl and GnuPG.

    vault.py PROGRAM FOLDER [HOW MANY RANDOM ONES]

PROGRAM is tests/mail/vault.omg, built. openssl and gpg make mails that it has to open and check, and
read those that it makes. Without gpg only the half with certificates is done. All keys are made here
and live only in FOLDER.
"""

import base64
import email
import email.message
import email.policy
import json
import os
import random
import re
import shutil
import subprocess
import sys
import time

program, folder = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
many = int(sys.argv[3]) if len(sys.argv) > 3 else 120
os.makedirs(folder, exist_ok=True)
os.chdir(folder)
good = bad = 0


def check(name, want, got):
    global good, bad
    if want == got:
        good += 1
    else:
        bad += 1
        print(f"WRONG {name}: wanted {want!r}, got {got!r}")


def run(*command, data=None, ok=True):
    p = subprocess.run(command, input=data, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if ok and p.returncode != 0:
        raise RuntimeError(f"{command}: {p.stderr.decode(errors='replace')}")
    return p.stdout if ok else (p.returncode, p.stdout, p.stderr.decode(errors="replace"))


NOW = int(time.time())
keeper = subprocess.Popen([program, folder + "/own", str(NOW)], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
count = 0


def ask(what, data=None, **more):
    """[answer, bytes]"""
    global count
    count += 1
    if data is not None:
        with open("in", "wb") as f:
            f.write(data)
    if os.path.exists("out"):
        os.remove("out")
    keeper.stdin.write(json.dumps({"what": what, "in": "" if data is None else "in", "out": "out", "now": int(time.time()), **more}).encode() + b"\n")
    keeper.stdin.flush()
    line = keeper.stdout.readline()
    if not line:
        raise RuntimeError(f"it has ended at {what}")
    with open("out", "rb") as f:
        return json.loads(line), f.read()


def opened(mail, meets=True, **more):
    a, b = ask({"do": "open", "meets": meets}, mail, **more)
    if "why" in a:
        raise RuntimeError(a["why"])
    return a["found"], a["shows"]


def crlf(b):
    return re.sub(rb"\r?\n", b"\r\n", b)


def mail(body, subject="Tea", sender="Bob <bob@example.org>", to="Ada <ada@example.org>", more=""):
    head = f"From: {sender}\nTo: {to}\nSubject: {subject}\nDate: {email.utils.formatdate(NOW)}\nMessage-ID: <{random.random()}@example.org>\nMIME-Version: 1.0\n{more}"
    return crlf(head.encode()) + body


def part(text, more="", head=""):
    return crlf(f"Content-Type: text/plain; charset=utf-8{more}\n{head}\n".encode()) + crlf(text.encode())


def signs(v):
    return [(s["state"], s["trust"], s["fits"]) for s in v["signs"]]


# === certificates ===============================================================================

run("openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-keyout", "ca.key", "-out", "ca.crt", "-days", "900", "-subj", "/CN=Test Authority",
    "-addext", "basicConstraints=critical,CA:TRUE", "-addext", "keyUsage=critical,keyCertSign,cRLSign")


def certificate(name, address, kind, usage, by=True, days="400"):
    new = ["-newkey", "rsa:2048"] if kind == "rsa" else ["-newkey", "ec", "-pkeyopt", "ec_paramgen_curve:" + kind]
    run("openssl", "req", *new, "-nodes", "-keyout", name + ".key", "-out", name + ".csr", "-subj", f"/CN={name.title()} Example")
    with open(name + ".ext", "w") as f:
        f.write(f"basicConstraints=CA:FALSE\nkeyUsage=critical,{usage}\nextendedKeyUsage=emailProtection\nsubjectAltName=email:{address}\nsubjectKeyIdentifier=hash\n")
    sign = ["-CA", "ca.crt", "-CAkey", "ca.key", "-CAcreateserial"] if by else ["-signkey", name + ".key"]
    run("openssl", "x509", "-req", "-in", name + ".csr", "-out", name + ".crt", "-days", days, "-extfile", name + ".ext", *sign)
    run("openssl", "pkcs12", "-export", "-inkey", name + ".key", "-in", name + ".crt", "-certfile", "ca.crt", "-out", name + ".p12", "-passout", "pass:engine room", "-name", name)


certificate("ada", "ada@example.org", "rsa", "digitalSignature,keyEncipherment")
certificate("bob", "bob@example.org", "P-256", "digitalSignature,keyAgreement")
time.sleep(1.1)                      # it is newer than his first one
certificate("newbob", "bob@example.org", "P-384", "digitalSignature,keyAgreement")
certificate("eve", "bob@example.org", "P-256", "digitalSignature,keyAgreement", by=False)
certificate("carol", "carol@example.org", "rsa", "digitalSignature,keyEncipherment")

check("there are no keys yet", [], ask({"do": "own"})[0]["own"])
data = open("ada.p12", "rb").read()
check("a certificate with another password", "that is not its password", ask({"do": "take", "password": "engine", "new": "", "keeps": False}, data)[0].get("why"))
one = ask({"do": "take", "password": "engine room", "new": "", "keeps": False}, data)[0]["one"]
check("one's own certificate", ("smime", "Ada Example", ["ada@example.org"], True, True, "Test Authority", ""), tuple(one[k] for k in ("how", "name", "mails", "signs", "reads", "by", "state")))
ada_cert = one["print"]
check("its file can only be read by its owner", 0o600, os.stat(f"own/{ada_cert[:16]}.p12").st_mode & 0o777)


def smime(who, text, *how, more="", **words):
    """What openssl makes of it: signed by somebody, or encrypted for people, as a mail."""
    data = part(text, more) if isinstance(text, str) else text
    out = run("openssl", "cms", "-sign" if who else "-encrypt", "-binary", *(["-signer", who + ".crt", "-inkey", who + ".key", "-certfile", "ca.crt", "-md", "sha256"] if who else []), *how, data=data)
    out = out[out.index(b"MIME-Version: 1.0\n") + 18:]
    # it leaves the ends of lines as they are inside of what was signed
    head, rest = out.split(b"\n\n", 1)
    if who and "-nodetach" not in how:
        mark = re.search(rb'boundary="([^"]+)"', head)[1]
        begin = rest.index(b"--" + mark + b"\n")
        rest = b"--" + mark + b"\r\n" + data + b"\r\n" + crlf(rest[rest.index(b"--" + mark + b"\n", begin + 5):])
        assert data in rest
        return mail(crlf(head) + b"\r\n\r\n" + rest, **words)
    return mail(crlf(head) + b"\r\n\r\n" + crlf(rest), **words)


TEXT = "The tea is ready.\nZoë\n"
v, shows = opened(smime("bob", TEXT))
check("signed with a certificate", ("smime", False, True, [("right", "new", True)]), (v["how"], v["locked"], v["opened"], signs(v)))
check("who vouches for it", ("Test Authority", "Bob Example", ["bob@example.org"]), tuple(v["signs"][0][k] for k in ("over", "name", "mails")))
check("the text of it", ([TEXT], [], "signed", "Tea"), (shows["texts"], shows["files"], shows["looks"], shows["subject"]))
check("the time of it", True, abs(v["signs"][0]["made"] - NOW) < 100)
m = smime("bob", TEXT)
check("the same person again", [("right", "seen", True)], signs(opened(m)[0]))
check("somebody has changed the text", [("wrong", "", False)], signs(opened(m.replace(b"tea is ready", b"tea is cold"))[0]))
check("signed around it", [("right", "seen", True)], signs(opened(smime("bob", TEXT, "-nodetach"))[0]))
check("the text of that", [TEXT], opened(smime("bob", TEXT, "-nodetach"))[1]["texts"])
check("it is from another address", [("right", "", False)], signs(opened(smime("bob", TEXT, sender="Eve <eve@example.org>"))[0]))
check("somebody with the same address, for whom nobody vouches", [("right", "other", True)], signs(opened(smime("eve", TEXT))[0]))
check("and the old one stays", [("right", "seen", True)], signs(opened(m)[0]))
check("the other one is known", (True, False), tuple(ask({"do": "known"})[0]["known"][0][k] is not None if k == "other" else ask({"do": "known"})[0]["known"][0][k] for k in ("other", "sure")))
check("a new one from the same authority", [("right", "seen", True)], signs(opened(smime("newbob", TEXT))[0]))
check("it has replaced the old one", 1, len(ask({"do": "known"})[0]["known"]))
print_of = ask({"do": "known"})[0]["known"][0]["print"]
ask({"do": "confirm", "address": "bob@example.org", "how": "smime", "print": print_of, "yes": True})
check("the user has compared it", [("right", "sure", True)], signs(opened(smime("newbob", TEXT))[0]))
ask({"do": "confirm", "address": "bob@example.org", "how": "smime", "print": print_of, "yes": False})
os.makedirs("own/known", exist_ok=True)
shutil.copy("ca.crt", "own/known/authority.crt")
check("the user knows the authority", [("right", "led", True)], signs(opened(smime("newbob", TEXT))[0]))
os.remove("own/known/authority.crt")
check("in the folder for spam nobody is remembered", ([("right", "", True)], 1), (signs(opened(smime("carol", TEXT, sender="Carol <carol@example.org>"), meets=False)[0]), len(ask({"do": "known"})[0]["known"])))
check("many years later the signature still counts for its time", [("right", "seen", True)], signs(opened(m := smime("newbob", TEXT), now=NOW + 86400 * 800)[0]))
run("openssl", "x509", "-req", "-in", "bob.csr", "-out", "old.crt", "-days", "1", "-extfile", "bob.ext", "-CA", "ca.crt", "-CAkey", "ca.key", "-CAcreateserial")

for name, how in [("AES-128", ["-aes128"]), ("AES-256", ["-aes256"]), ("AES-GCM", ["-aes-256-gcm"]), ("Triple DES", ["-des3"]), ("OAEP", ["-aes256", "-recip", "ada.crt", "-keyopt", "rsa_padding_mode:oaep"])]:
    m = smime("", TEXT, *how, *([] if name == "OAEP" else ["-recip", "ada.crt"]), "-recip", "carol.crt")
    v, shows = opened(m, fresh=True)
    check(f"encrypted with {name}, while the key is locked", ("smime", True, False, "locked", ada_cert), (v["how"], v["locked"], v["opened"], v["why"], (v["key"] or {}).get("print")))
    check("another password", "that is not its password", ask({"do": "unlock", "print": ada_cert, "password": "room", "keeps": False})[0].get("why"))
    check("the right one", None, ask({"do": "unlock", "print": ada_cert, "password": "engine room", "keeps": False})[0].get("why"))
    v, shows = opened(m)
    check(f"encrypted with {name}", (True, True, [], name == "AES-GCM", [TEXT]), (v["locked"], v["opened"], v["signs"], v["whole"], shows["texts"]))
m = smime("", TEXT, "-aes256", "-recip", "carol.crt")
check("encrypted for somebody else", (False, "no key"), (lambda v: (v["opened"], v["why"]))(opened(m)[0]))
inner = part(TEXT, '; protected-headers="v1"', "Subject: Tea at five\nFrom: Bob <bob@example.org>\n")
inner = smime("bob", inner)
inner = inner[inner.index(b"Content-Type:"):]
m = smime("", inner, "-aes256", "-recip", "ada.crt", subject="...")
v, shows = opened(m)
check("signed and then encrypted", (True, [("right", "seen", True)], False, "Tea at five", [TEXT]), (v["locked"], signs(v), v["around"], shows["subject"], shows["texts"]))
outer = smime("eve", m[m.index(b"Content-Type:"):] if b"Content-Type:" in m else m, subject="...", sender="Eve <eve@example.org>")
v, shows = opened(outer)
check("somebody has signed the encrypted mail of somebody else", (True, [("right", "", False)], [TEXT]), (v["around"], signs(v), shows["texts"]))

# === GnuPG ======================================================================================

with_gpg = shutil.which("gpg") is not None
if with_gpg:
    home = subprocess.run(["mktemp", "-d", "/tmp/omg-gpg.XXXXXX"], stdout=subprocess.PIPE).stdout.decode().strip()
    os.environ["GNUPGHOME"] = home
    quiet = ["gpg", "--batch", "--yes", "--quiet", "--no-tty", "--pinentry-mode", "loopback", "--trust-model", "always"]

    def key(name, address, kind):
        run(*quiet, "--passphrase", "", "--quick-gen-key", f"{name} <{address}>", kind, "default", "never")
        out = run("gpg", "--batch", "--with-colons", "--list-keys", f"={name} <{address}>").decode()
        number = [line.split(":")[9] for line in out.split("\n") if line.startswith("fpr")][0]
        if kind != "future-default":
            run(*quiet, "--passphrase", "", "--quick-add-key", number, kind, "encr", "never")
        return number

    try:
        bob = key("Bob", "bob@example.org", "future-default")
        mallory = key("Bob Two", "bob@example.org", "rsa2048")
        dave = key("Dave", "dave@example.org", "rsa2048")

        one = ask({"do": "make", "name": "Ada Lovelace", "mail": "ada@example.org", "password": "difference", "keeps": False})[0]["one"]
        ada_pgp = one["print"]
        check("a key made here", ("pgp", "Ada Lovelace", ["ada@example.org"], True, True, "", 0), tuple(one[k] for k in ("how", "name", "mails", "signs", "reads", "state", "until")))
        check("both are there", 2, len(ask({"do": "own"})[0]["own"]))
        public = ask({"do": "public", "print": ada_pgp})[1]
        run(*quiet, "--import", data=public)
        check("GnuPG knows it", True, f"fpr:::::::::{ada_pgp}:" in run("gpg", "--batch", "--with-colons", "--list-keys", "ada@example.org").decode())

        def armored(who, wants="--export"):
            return base64.b64encode(run("gpg", "--batch", "--export-options", "export-minimal", wants, who)).decode()

        def signature(who, data, *how):
            return run(*quiet, "--local-user", who, "--armor", *(how or ["--detach-sign"]), data=data)

        def pgp_signed(who, text, more="", data=None, **words):
            data = data or part(text, more)
            sig = crlf(signature(who, data))
            head = b'Content-Type: multipart/signed; micalg=pgp-sha512; protocol="application/pgp-signature"; boundary="b1"\r\n\r\n--b1\r\n'
            return mail(head + data + b"\r\n--b1\r\nContent-Type: application/pgp-signature; name=signature.asc\r\n\r\n" + sig + b"\r\n--b1--\r\n", **words)

        def pgp_sealed(data, *how, readers=("ada@example.org",), **words):
            out = run(*quiet, "--armor", "--encrypt", *how, *[x for r in readers for x in ("--recipient", r)], data=data)
            head = b'Content-Type: multipart/encrypted; protocol="application/pgp-encrypted"; boundary="b2"\r\n\r\n--b2\r\nContent-Type: application/pgp-encrypted\r\n\r\nVersion: 1\r\n\r\n--b2\r\nContent-Type: application/octet-stream; name=encrypted.asc\r\n\r\n'
            return mail(head + crlf(out) + b"\r\n--b2--\r\n", **words)

        check("signed by somebody whose key is not here", [("missing", "", False)], signs(opened(pgp_signed(bob, TEXT))[0]))
        with_key = f"Autocrypt: addr=bob@example.org; prefer-encrypt=mutual; keydata=\n {armored(bob)}\n"
        v, shows = opened(pgp_signed(bob, TEXT, more="") if False else pgp_signed(bob, TEXT, more="", data=None, **{"subject": "Tea"}).replace(b"MIME-Version: 1.0\r\n", b"MIME-Version: 1.0\r\n" + crlf(with_key.encode())))
        check("its key comes along", ([("right", "new", True)], [TEXT], ["Bob"]), (signs(v), shows["texts"], [s["name"] for s in v["signs"]]))
        m = pgp_signed(bob, TEXT)
        check("the same person again", [("right", "seen", True)], signs(opened(m)[0]))
        check("somebody has changed the text", [("wrong", "seen", True)], signs(opened(m.replace(b"tea is ready", b"tea is cold"))[0]))
        check("it is from another address", [("right", "", False)], signs(opened(m.replace(b"bob@example.org", b"eve@example.org"))[0]))
        key_file = b'Content-Type: multipart/mixed; boundary="b3"\r\n\r\n--b3\r\n' + part(TEXT) + b"\r\n--b3\r\nContent-Type: application/pgp-keys; name=key.asc\r\nContent-Transfer-Encoding: base64\r\n\r\n" + crlf(base64.encodebytes(run("gpg", "--batch", "--export", mallory))) + b"--b3--"
        v, shows = opened(pgp_signed(mallory, "", data=key_file))
        check("another key for the same address, as a file", ([("right", "other", True)], ["key.asc"]), (signs(v), shows["files"]))
        ask({"do": "refuse", "address": "bob@example.org", "how": "pgp"})
        check("the user does not want it", None, [k for k in ask({"do": "known"})[0]["known"] if k["how"] == "pgp"][0]["other"])
        opened(pgp_signed(mallory, "", data=key_file))
        ask({"do": "change", "address": "bob@example.org", "how": "pgp"})
        check("the user takes it", ([("right", "seen", True)], [("right", "other", True)]), (signs(opened(pgp_signed(mallory, TEXT))[0]), signs(opened(pgp_signed(bob, "", data=key_file.replace(crlf(base64.encodebytes(run("gpg", "--batch", "--export", mallory))), crlf(base64.encodebytes(run("gpg", "--batch", "--export", bob))))))[0])))
        ask({"do": "change", "address": "bob@example.org", "how": "pgp"})
        ask({"do": "confirm", "address": "bob@example.org", "how": "pgp", "print": bob, "yes": True})
        check("the user has compared it", [("right", "sure", True)], signs(opened(m)[0]))

        for name, header, met in [
            ("a key in the header alone", f"Autocrypt: addr=dave@example.org; keydata={armored(dave)}\n", "new"), ("the same once more", f"Autocrypt: addr=dave@example.org; keydata={armored(dave)}\n", ""),
            ("one for another address", f"Autocrypt: addr=bob@example.org; keydata={armored(mallory)}\n", ""), ("two of them", 2 * f"Autocrypt: addr=dave@example.org; keydata={armored(mallory)}\n", ""),
            ("one with something nobody knows", f"Autocrypt: addr=dave@example.org; new=1; keydata={armored(mallory)}\n", ""), ("with something that can be left out", f"Autocrypt: addr=dave@example.org; _new=1; keydata={armored(mallory)}\n", "other"),
            ("a damaged one", "Autocrypt: addr=dave@example.org; keydata=AAAA\n", ""),
        ]:
            v, shows = opened(mail(part(TEXT), sender="Dave <dave@example.org>", more=header))
            check(name, (met, "", [TEXT], "key"), (v["met"], v["how"], shows["texts"], shows["looks"]))

        sealed = pgp_sealed(part(TEXT, '; protected-headers="v1"', "Subject: Tea at five\n"), "--sign", "--local-user", bob, subject="...")
        v, shows = opened(sealed, fresh=True)
        check("encrypted, while the key is locked", (True, False, "locked", ada_pgp), (v["locked"], v["opened"], v["why"], (v["key"] or {}).get("print")))
        check("another password", "that is not its password", ask({"do": "unlock", "print": ada_pgp, "password": "engine", "keeps": False})[0].get("why"))
        check("the right one", None, ask({"do": "unlock", "print": ada_pgp, "password": "difference", "keeps": False})[0].get("why"))
        v, shows = opened(sealed)
        check("encrypted and signed", (True, True, True, [("right", "sure", True)], "Tea at five", [TEXT], []), (v["locked"], v["opened"], v["whole"], signs(v), shows["subject"], shows["texts"], shows["files"]))
        check("without a signature", (True, [], [TEXT]), (lambda v, s: (v["opened"], v["signs"], s["texts"]))(*opened(pgp_sealed(part(TEXT)))))
        check("for somebody else", "no key", opened(pgp_sealed(part(TEXT), readers=[dave]))[0]["why"])
        check("without saying for whom", [TEXT], opened(pgp_sealed(part(TEXT), "--throw-keyids", readers=[dave, "ada@example.org"]))[1]["texts"])
        i = sealed.index(b"END PGP MESSAGE") - 200
        check("damaged on the way", (False, "changed"), (lambda v: (v["opened"], v["why"]))(opened(sealed[:i] + (b"A" if sealed[i:i + 1] != b"A" else b"B") + sealed[i + 1:])[0]))
        v, shows = opened(pgp_sealed(pgp_signed(bob, TEXT).split(b"MIME-Version: 1.0\r\n", 1)[1]))
        check("a signed mail in an encrypted one", ([("right", "sure", True)], [TEXT]), (signs(v), shows["texts"]))
        mixed = sealed.replace(b'multipart/encrypted; protocol="application/pgp-encrypted"', b"multipart/mixed").replace(b"\r\n\r\n--b2\r\n", b"\r\n\r\n--b2\r\nContent-Type: text/plain\r\n\r\n\r\n--b2\r\n", 1)
        check("what some servers make of it", (True, [TEXT]), (lambda v, s: (v["opened"], s["texts"]))(*opened(mixed)))

        text = "- a list\nFrom here\n\ntrailing  \nZoë\n"
        clear = signature(bob, text.encode(), "--clearsign")
        v, shows = opened(mail(part("") + crlf(b"Not signed.\n") + b"") if False else mail(crlf(b"Content-Type: text/plain; charset=utf-8\n\n") + crlf(clear) + b"-- \r\nnot signed\r\n"))
        check("a signed text", ([("right", "sure", True)], ["- a list\nFrom here\n\ntrailing\nZoë"]), (signs(v), shows["texts"]))
        check("the same, changed", [("wrong", "sure", True)], signs(opened(mail(crlf(b"Content-Type: text/plain; charset=utf-8\n\n") + crlf(clear).replace(b"From here", b"From there")))[0]))
        old = run(*quiet, "--armor", "--encrypt", "--sign", "--local-user", bob, "--recipient", "ada@example.org", data=TEXT.encode())
        v, shows = opened(mail(crlf(b"Content-Type: text/plain; charset=utf-8\n\n") + crlf(old)))
        check("an encrypted text", (True, [("right", "sure", True)], [TEXT], "sealed"), (v["locked"], signs(v), shows["texts"], shows["looks"]))
        v, shows = opened(mail(crlf(b"Content-Type: text/plain; charset=utf-8\n\nLook at this:\n\n") + crlf(old)))
        check("one in the middle of something else is no encrypted mail", ("", ""), (v["how"], shows["looks"]))
        listed = pgp_signed(bob, TEXT)
        at = listed.index(b"Content-Type:")
        listed = listed[:at] + b'Content-Type: multipart/mixed; boundary="b9"\r\n\r\n--b9\r\n' + listed[at:] + b"\r\n--b9\r\nContent-Type: text/plain\r\n\r\nThe list\r\n--b9--\r\n"
        check("nor is one that a list has added something to", ("", [TEXT, "The list"]), (lambda v, s: (v["how"], s["texts"]))(*opened(listed)))
        v, shows = opened(pgp_sealed(part(TEXT, '; hp="cipher"', "Subject: Tea\nFrom: Eve <eve@example.org>\n"), "--sign", "--local-user", bob))
        check("inside it is from somebody else", ("eve@example.org", ["bob@example.org"]), (v["from"], shows["from"]))

        # --- the other way round ---
        other = ask({"do": "take", "password": "", "new": "analytical", "keeps": False}, run(*quiet, "--passphrase", "", "--armor", "--export-secret-keys", dave))[0]
        check("a key of GnuPG without a password gets one", (dave, "that is not its password"), (other.get("one", {}).get("print"), ask({"do": "unlock", "print": dave, "password": "", "keeps": False}, fresh=True)[0].get("why")))
        check("and it wants one", "it has no password", ask({"do": "take", "password": "", "new": "", "keeps": False}, run(*quiet, "--passphrase", "", "--export-secret-keys", dave))[0].get("why"))
        ask({"do": "drop", "print": dave})
        check("keys of others in a file", [("pgp", dave, ["dave@example.org"])], [(p["how"], p["print"], p["mails"]) for p in ask({"do": "take", "password": "", "new": "", "keeps": False}, run("gpg", "--batch", "--armor", "--export", dave))[0]["people"]])
        ask({"do": "keep", "address": "dave@example.org"}, run("gpg", "--batch", "--armor", "--export", dave))
        for p, word in [(ada_pgp, "difference"), (ada_cert, "engine room")]:
            ask({"do": "unlock", "print": p, "password": word, "keeps": False})
        copy = ask({"do": "copy", "print": ada_pgp, "password": "for the drawer"})[1]
        run(*quiet, "--passphrase", "for the drawer", "--import", data=copy)
        copy = ask({"do": "copy", "print": ada_cert, "password": "for the drawer"})[1]
        check("a copy of the certificate", True, b"PRIVATE KEY" in run("openssl", "pkcs12", "-nodes", "-passin", "pass:for the drawer", data=copy))
    except Exception:
        shutil.rmtree(home, ignore_errors=True)
        raise

# === what is made here ==============================================================================

for p, word in [(ada_cert, "engine room")]:
    ask({"do": "unlock", "print": p, "password": word, "keeps": False})
can = ask({"do": "can", "addresses": ["bob@example.org", "nobody@example.org", "ada@example.org"]})[0]["can"]
check("whom one can write to", [("" if with_gpg else "none", "", with_gpg), ("none", "none", False), ("" if with_gpg else "none", "", False)], [(c["pgp"], c["smime"], c["sure"]) for c in can])
check("not to somebody without a key", True, "nobody@example.org" in ask({"do": "seal", "how": "smime", "sign": "", "to": ["nobody@example.org"], "me": "ada@example.org"}, mail(part(TEXT)))[0]["why"])

letter = email.message.EmailMessage(policy=email.policy.SMTP)
letter["From"], letter["To"], letter["Bcc"], letter["Subject"], letter["Date"], letter["Message-ID"] = "Ada <ada@example.org>", "Bob <bob@example.org>", "carol@example.org", "Tea at five, Zoë", email.utils.formatdate(NOW), "<1@example.org>"
letter.set_content("From here\n.\nZoë\n")
letter.add_attachment(bytes(range(256)) * 40, maintype="application", subtype="octet-stream", filename="all.bin")
letter = letter.as_bytes()


def look(name, inner, sealed):
    """What the other program has got out: a part with its header."""
    inside = email.message_from_bytes(inner, policy=email.policy.SMTP)
    check(name + ": the text", "From here\n.\nZoë\n", inside.get_body().get_content().replace("\r\n", "\n"))
    check(name + ": the file", [bytes(range(256)) * 40], [a.get_content() for a in inside.iter_attachments()])
    check(name + ": the header", ("Tea at five, Zoë", "Bob <bob@example.org>", "cipher" if sealed else "clear"), (str(inside["Subject"]), str(inside["To"]), inside["Content-Type"].params.get("hp")))


for how in ["smime", "pgp"] if with_gpg else ["smime"]:
    for sign in [True, False]:
        for sealed in [True, False]:
            if not sign and not sealed:
                continue
            name = f"{how}{' signed' if sign else ''}{' encrypted' if sealed else ''}"
            a, out = ask({"do": "seal", "how": how, "sign": (ada_pgp if how == "pgp" else ada_cert) if sign else "", "to": ["bob@example.org"] if sealed else None, "me": "ada@example.org"}, letter)
            check(name, None, a.get("why"))
            check(name + ": lines", (True, True), (b"\n" not in out.replace(b"\r\n", b""), max(len(x) for x in out.split(b"\r\n")) < 200))
            outside = email.message_from_bytes(out, policy=email.policy.SMTP)
            check(name + ": what everybody sees", ("[...]" if sealed else "Tea at five, Zoë", "Bob <bob@example.org>", None if sealed else "carol@example.org"), (str(outside["Subject"]), str(outside["To"]), outside["Bcc"] and str(outside["Bcc"])))
            if sealed:
                check(name + ": nothing of it can be read", False, b"Tea at" in out or b"all.bin" in out or b"carol" in out)
            inner = out
            if how == "smime":
                if sealed:
                    inner = run("openssl", "cms", "-decrypt", "-binary", "-recip", "newbob.crt", "-inkey", "newbob.key", data=inner)
                    check(name + ": one can read it oneself", True, inner == run("openssl", "cms", "-decrypt", "-binary", "-recip", "ada.crt", "-inkey", "ada.key", data=out))
                if sign:
                    code, inner, said = run("openssl", "cms", "-verify", "-CAfile", "ca.crt", data=inner, ok=False)
                    check(name + ": openssl", (0, True, ""), (code, "Verification successful" in said, "" if code == 0 else said))
            else:
                if sealed:
                    block = [p for p in outside.walk() if p.get_content_type() == "application/octet-stream"][0].get_payload(decode=True)
                    code, inner, said = run(*quiet, "--status-fd", "2", "--decrypt", data=block, ok=False)
                    check(name + ": GnuPG", (0, True, sign), (code, "DECRYPTION_OKAY" in said, f"VALIDSIG {ada_pgp}" in said))
                else:
                    mark = re.search(rb'boundary="([^"]+)"', out)[1]
                    _, inner, below, _ = out.split(b"--" + mark)
                    inner = inner[2:-2]
                    with open("text", "wb") as f:
                        f.write(inner)
                    code, _, said = run(*quiet, "--status-fd", "2", "--verify", "-", "text", data=below.split(b"\r\n\r\n", 1)[1], ok=False)
                    check(name + ": GnuPG", (0, True), (code, f"VALIDSIG {ada_pgp}" in said))
            look(name, inner, sealed)
            v, shows = opened(out)
            check(name + ": read again", (sealed, [("right", "own", True)] if sign else [], "Tea at five, Zoë", ["From here\n.\nZoë\n"], ["all.bin"], [10240], ["carol@example.org"], ""),
                  (v["locked"], signs(v), shows["subject"], shows["texts"], shows["files"], shows["sizes"], shows["bcc"], v["from"]))

# === what is damaged ================================================================================

random.seed(int(os.environ.get("SEED", NOW)))
those = [(smime("newbob", TEXT), [TEXT]), (smime("newbob", TEXT, "-nodetach"), [TEXT]), (smime("", inner, "-aes256", "-recip", "ada.crt"), None)]
if with_gpg:
    those += [(pgp_signed(bob, TEXT), [TEXT]), (sealed_mail := pgp_sealed(part(TEXT), "--sign", "--local-user", bob), [TEXT]), (mail(crlf(b"Content-Type: text/plain; charset=utf-8\n\n") + crlf(clear)), ["- a list\nFrom here\n\ntrailing\nZoë"])]
slow = 0
for i in range(many):
    m, text = random.choice(those)
    m = bytearray(m)
    for _ in range(random.choice([1, 1, 2, 5])):
        at = random.randrange(m.index(b"MIME-Version") + 20, len(m))
        what = random.randrange(4)
        if what == 0:
            m[at] = random.randrange(256)
        elif what == 1:
            del m[at:at + random.choice([1, 3, 50, 2000])]
        elif what == 2:
            m[at:at] = m[at:at + random.choice([1, 5, 300])]
        else:
            m[at] ^= 1 << random.randrange(8)
        if len(m) < 700:
            break
    if b"MIME-Version" not in m:
        continue
    a, _ = ask({"do": "open", "meets": False}, bytes(m))
    slow = max(slow, a["took"])
    if "why" in a:
        check(f"damaged mail {i}", "an answer", a["why"])
        continue
    if text is not None and any(s["state"] == "right" for s in a["found"]["signs"]) and a["shows"]["texts"] != text and a["shows"]["texts"] != ["<" + text[0]]:
        # the kind and the length of a part are not text, but who has signed it has signed them
        check(f"damaged mail {i} counts as signed", text, a["shows"]["texts"])
    else:
        good += 1
check("nothing damaged takes long", True, slow < 5000)

keeper.stdin.close()
check("it ends", 0, keeper.wait(10))
if with_gpg:
    subprocess.run(["gpgconf", "--kill", "gpg-agent"], stderr=subprocess.DEVNULL)
    shutil.rmtree(home, ignore_errors=True)
print(f"{good} right, {bad} wrong, {count} questions" + ("" if with_gpg else ", without GnuPG"))
