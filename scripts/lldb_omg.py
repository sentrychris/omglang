# lldb_omg.py: OMG's values in lldb as they are written in a program.
#
#   omg --build --debug prog.omg prog
#   lldb -O "command script import scripts/lldb_omg.py" prog
#
# The same as gdb-omg.py beside it, for the debugger of macOS. lldb does not
# know that the parts of a value depend on its kind, so this reads them from the
# program's memory. Where they are is in src/backends/dwarf.omg, value_types().

import struct

import lldb

ITEMS = 20          # how many items of a list or a dict are shown
DEPTH = 4           # and how many of them inside one another

INT, FLOAT, BOOL, NONE, UNSET = 0, 1, 2, 3, 4
TEXT, LIST, DICT, PROC, CELL, BYTES = 8, 9, 10, 11, 12, 13


class Gone(Exception):
    pass


class Memory:
    def __init__(self, process):
        self.process = process

    def bytes(self, address, size):
        if size <= 0:
            return b""
        error = lldb.SBError()
        data = self.process.ReadMemory(address, size, error)
        if not error.Success() or data is None or len(data) < size:
            raise Gone("nothing can be read at 0x%x" % address)
        return data

    def word(self, address):
        return struct.unpack("<Q", self.bytes(address, 8))[0]

    def text(self, address, limit=200):
        size = self.word(address + 16)
        data = self.bytes(address + 32, min(size, limit))
        return data.decode("utf-8", "replace") + ("..." if size > limit else "")


def quoted(text):
    return '"%s"' % text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def row(parts, length):
    return ", ".join(parts) + (", ..." if length > len(parts) else "")


# The value at an address: 8 bytes, and behind them 8 that say what they are.
def shown(memory, address, depth=0):
    data, kind = struct.unpack("<QQ", memory.bytes(address, 16))
    if kind == INT:
        return str(data - (1 << 64) if data >> 63 else data)
    if kind == FLOAT:
        return repr(struct.unpack("<d", struct.pack("<Q", data))[0])
    if kind == BOOL:
        return "true" if data else "false"
    if kind == NONE:
        return "none"
    if kind == UNSET:
        return "(not set)"
    if kind == TEXT:
        return quoted(memory.text(data))
    if kind == PROC:
        return "<proc %s>" % memory.text(memory.word(data + 16))
    if kind == CELL:
        return shown(memory, data + 8, depth)
    if kind not in (LIST, DICT, BYTES):
        return "<kind %d>" % kind
    count, items = memory.word(data + 8), memory.word(data + 24)
    if kind == BYTES:
        return "<bytes [%s]>" % row([str(b) for b in memory.bytes(items, min(count, ITEMS))], count)
    if kind == LIST:
        if depth >= DEPTH:
            return "[...]" if count else "[]"
        return "[%s]" % row([shown(memory, items + 16 * i, depth + 1) for i in range(min(count, ITEMS))], count)
    if depth >= DEPTH:
        return "{...}" if count else "{}"
    parts, name = [], ""
    for key, value in entries(memory, items, count):
        if len(parts) + (name != "") >= ITEMS:
            break
        if key == "__class__" and memory.word(value + 8) == DICT:
            name = class_name(memory, memory.word(value))
        else:
            parts.append("%s: %s" % (key, shown(memory, value, depth + 1)))
    return "%s{%s}" % (name, row(parts, count - (name != "")))


# The keys of a dict with `count` of them, and where their values are.
def entries(memory, at, count):
    while count > 0:
        key = memory.word(at)
        if key:                             # and not one that was deleted
            yield memory.text(key), at + 16
            count -= 1
        at += 32


# A class is a dict as well, and says its name.
def class_name(memory, address):
    for key, value in entries(memory, memory.word(address + 24), memory.word(address + 8)):
        if key == "__name__":
            return memory.text(memory.word(value)) + " "
    return "object "


def summary(value, _):
    address = value.GetNonSyntheticValue().GetLoadAddress()
    if address == lldb.LLDB_INVALID_ADDRESS:
        return "<not in memory>"
    try:
        return shown(Memory(value.GetProcess()), address)
    except Gone as err:                     # memory that is not a value yet
        return "<%s>" % err


def __lldb_init_module(debugger, _):
    debugger.HandleCommand('type summary add -F "%s.summary" value' % __name__)
