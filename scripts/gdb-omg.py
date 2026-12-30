# gdb-omg.py: OMG's values in gdb as they are written in a program.
#
#   omg --build --debug prog.omg prog
#   gdb -x scripts/gdb-omg.py prog
#
# Without this file gdb shows the parts of a value: {kind = Int, int = 3}.
# gdb can only be extended in Python, which is why this is not OMG. It
# reads the program's memory and nothing else, so it also works on a core
# file. docs/07-debugging.md has an example.

import gdb

ITEMS = 20          # how many items of a list or a dict are shown
DEPTH = 4           # and how many of them inside one another

INT, FLOAT, BOOL, NONE, UNSET = 0, 1, 2, 3, 4
TEXT, LIST, DICT, PROC, CELL, BYTES = 8, 9, 10, 11, 12, 13


def quoted(text):
    return '"%s"' % text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def text_of(pointer, limit=200):
    size = int(pointer["bytes"])
    if size == 0:       # newer versions of gdb read no 0 bytes
        return ""
    start = int(pointer) + pointer.type.target().fields()[2].bitpos // 8
    data = gdb.selected_inferior().read_memory(start, min(size, limit)).tobytes()
    return data.decode("utf-8", "replace") + ("..." if size > limit else "")


def row(parts, length):
    return ", ".join(parts) + (", ..." if length > len(parts) else "")


# The value at an address. gdb gives every item of an array the form of
# the first one, and here each has its own.
def value_at(address):
    kind = gdb.lookup_type("struct value").pointer()
    return gdb.Value(int(address)).cast(kind).dereference()


def shown(value, depth=0):
    kind = int(value["kind"])
    if kind == INT:
        return str(int(value["int"]))
    if kind == FLOAT:
        return str(value["float"])
    if kind == BOOL:
        return "true" if int(value["bool"]) else "false"
    if kind == NONE:
        return "none"
    if kind == UNSET:
        return "(not set)"
    if kind == TEXT:
        return quoted(text_of(value["text"]))
    if kind == PROC:
        return ("<proc %s" % text_of(value["proc"]["name"])).rstrip() + ">"
    if kind == CELL:
        return shown(value["cell"]["value"], depth)
    if kind == BYTES:
        it = value["bytes"].dereference()
        count = int(it["length"])
        return "<bytes [%s]>" % row([str(int(it["items"][i])) for i in range(min(count, ITEMS))], count)
    if kind == LIST:
        it = value["list"].dereference()
        count = int(it["length"])
        if depth >= DEPTH:
            return "[...]" if count else "[]"
        start = int(it["items"].address)
        return "[%s]" % row([shown(value_at(start + 16 * i), depth + 1) for i in range(min(count, ITEMS))], count)
    if kind == DICT:
        it = value["dict"].dereference()
        count = int(it["length"])
        if depth >= DEPTH:
            return "{...}" if count else "{}"
        parts, name, i = [], "", 0
        while len(parts) + (name != "") < min(count, ITEMS):
            entry = it["entries"][i]
            i += 1
            if int(entry["key"]) == 0:      # a key that was deleted
                continue
            key = text_of(entry["key"])
            value = value_at(entry["value"].address)
            if key == "__class__" and int(value["kind"]) == DICT:
                name = class_name(value["dict"].dereference())
            else:
                parts.append("%s: %s" % (key, shown(value, depth + 1)))
        return "%s{%s}" % (name, row(parts, count - (name != "")))
    return "<kind %d>" % kind


# A class is a dict as well, and says its name.
def class_name(it):
    for i in range(int(it["length"])):
        entry = it["entries"][i]
        if int(entry["key"]) and text_of(entry["key"]) == "__name__":
            return text_of(value_at(entry["value"].address)["text"]) + " "
    return "object "


class ValuePrinter:
    def __init__(self, value):
        self.value = value

    def to_string(self):
        try:
            text = shown(self.value)
            terminal = gdb.host_charset()
            return text.encode(terminal, "backslashreplace").decode(terminal)
        except gdb.error as err:            # memory that is not a value yet
            return "<%s>" % err


def printer(value):
    kind = value.type.strip_typedefs()
    if kind.code == gdb.TYPE_CODE_STRUCT and kind.tag == "value":
        return ValuePrinter(value)
    return None


gdb.pretty_printers.append(printer)
