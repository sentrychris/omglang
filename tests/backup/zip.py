# Says what is in a ZIP file, as zip_test.omg does, with Python's own module.

import hashlib, sys, zipfile

with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    for e in z.infolist():
        b = z.read(e)
        print(e.filename.encode("utf-8", "surrogateescape").hex(), len(b), hashlib.sha256(b).hexdigest(), "%o" % ((e.external_attr >> 16) & 0o7777))
