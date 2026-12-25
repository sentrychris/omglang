# Links as Windows makes them, in the current directory of a disk that ntfs-3g has mounted.
import os
import struct


def link(path, tag, data):
    os.setxattr(path, "system.ntfs_reparse_data", struct.pack("<IHH", tag, len(data), 0) + data, follow_symlinks=False)


def names(target, shown):
    a, b = target.encode("utf-16le"), shown.encode("utf-16le")
    return struct.pack("<HHHH", 0, len(a), len(a) + 2, len(b)), a + b"\0\0" + b + b"\0\0"


open("relative", "w").close()
head, text = names("a\\b\\linked", "a\\b\\linked")
link("relative", 0xA000000C, head + struct.pack("<I", 1) + text)
open("rooted", "w").close()
head, text = names("\\a\\hello.txt", "\\a\\hello.txt")
link("rooted", 0xA000000C, head + struct.pack("<I", 1) + text)
open("absolute", "w").close()
head, text = names("\\??\\C:\\a\\hello.txt", "C:\\a\\hello.txt")
link("absolute", 0xA000000C, head + struct.pack("<I", 0) + text)
os.mkdir("junction")
head, text = names("\\??\\C:\\a\\b", "C:\\a\\b")
link("junction", 0xA0000003, head + text)
open("linux", "w").close()
link("linux", 0xA000001D, struct.pack("<I", 2) + b"a/hello.txt")
