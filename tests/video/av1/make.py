#!/usr/bin/env python3
"""Build the maker of random films in AV1, and run it.

    python3 make.py FOLDER SEED HOW_MANY [LARGEST SIDE] [BITS, 0: ANY] [COLOURS: 400, 420, 422, 444, 0: ANY] [MOST PICTURES]

writes FOLDER/SEED.ivf and so on. writer.omg says how: it takes the place of what reads
bits in a copy of the decoder.
"""

import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(HERE, "..", "h265"))
from make import procs  # noqa: E402

# The names that writer.omg knows the questions of a head by, in the order in which they stand in the decoder.
NAMES = {
    "read_film": """profile still reduced level timed units per_second equal long model model_bits units model_time
        time_bits delay many points level tier model_too model_a model_b model_c delay_too delay_by wide high w h ids id_delta
        id_bits big filter_intra intra_edge interintra masked warped dual ordered distance ref_mvs screen_open screen
        whole_open whole hint_bits superres cdef restore deep twelve mono described primaries curve matrix full apart full
        ssx ssy between apart grain""",
    "read_size": "up_w h shown_other show_w show_h",
    "read_superres": "used by",
    "one_step": "any by",
    "read_tiles": "even more_across more_down across down tile_learn tile_size",
    "read_parts": "parts part_map part_guess data any value value",
    "read_edges": "edge edge2 edge3 edge4 sharp vary moved ref_any ref mode_any mode",
    "read_cdef_head": "damp bits y uv",
    "read_restore": "kind shift shift2 less",
    "read_skip_mode": "on",
    "read_motion": "moves rotzoom translation",
    "near_plain": "last more value",
    "read_grain": """any seed update of y_x y_y y_many from_y u_x u_y u_many v_x v_y v_many scale lag ar_y ar_u ar_v
        ar_shift shift mix_u mix_u mix_u mix_v mix_v mix_v overlap limited""",
    "read_head": """exists again moment_there id_there kind shown moment showable robust frozen screen whole id other_size
        hint primary removal_any removal refresh hint_there intrabc short last gold refs id_less as_that precise any_interp
        interp motions ref_mvs not_learned base apart weighted weight_y weight_u weight_v steps steps_by edge_steps
        edge_steps_by edge_steps_many tx_select select warps few_tx""",
}


def named(name, text):
    """A proc that reads a head, with a name in each question."""
    names = NAMES[name].split()
    part = {"read_film": "film", "read_head": "head", "near_plain": "near"}.get(name, name.replace("read_", "").replace("_head", ""))
    first, rest = text.split("\n", 1) if text.count("\n") > 1 else ("", text)
    found = len(re.findall(r"\bplain(?:_signed|_below|_long)?\(", rest))
    if found != len(names):
        sys.exit(f"make.py: {name} in tools/video/av1.omg has {found} questions, and here are names for {len(names)}")
    turn = iter(names)
    rest = re.sub(r"\bplain(_signed|_below|_long)?\(", lambda m: f'ask{m[1] or ""}("{part}.{next(turn)}", ', rest)
    return (first + "\n" if first else "") + rest.replace('", )', '")')


def joined():
    decoder = open(os.path.join(ROOT, "tools/video/av1.omg")).read()
    writer = open(os.path.join(HERE, "writer.omg")).read()
    decoder = re.sub(r'import "(?!\.\./|std/)', f'import "{ROOT}/tools/video/', decoder)
    decoder = re.sub(r'import "\.\./', f'import "{ROOT}/tools/', decoder)
    old, new = procs(decoder), procs(writer)
    for name, text in old.items():
        now = named(name, text) if name in NAMES else text
        if name in new:
            now = now.replace(f"proc {name}(", f"proc was_{name}(", 1) if f"was_{name}(" in writer else ""
        if now != text:
            decoder = decoder.replace(text, now)
    return decoder + writer


def main():
    if sys.argv[1:] == ["--print"]:
        print(joined())
        return
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, "make.omg")
        with open(path, "w") as f:
            f.write(joined())
        omg = os.environ.get("OMG", os.path.join(ROOT, "bin/omg"))
        sys.exit(subprocess.run([omg, path, *sys.argv[1:]]).returncode)


if __name__ == "__main__":
    main()
