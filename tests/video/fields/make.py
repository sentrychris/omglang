#!/usr/bin/env python3
"""Writes H.264 films whose pictures come as fields, as frames and as frames that mix both,
with what is in them chosen at random: python3 make.py FOLDER FROM TO writes FOLDER/N.264.

There is no encoder that writes pictures as single fields (libx264 only mixes). These films
have a first picture of noise and then only movement: every way to cut a square, references
to fields and frames of all kinds in lists that are put in another order, long-term ones,
weights, all kinds of direct prediction. The squares of later pictures have no numbers to
code: the films that libx264 makes have those. What they should look like says ffmpeg, on one
processor, because with several it is not always right about second fields:

    ffmpeg -threads 1 -i N.264 -f framecrc -
"""
import random
import sys


class Bits:
    def __init__(self):
        self.s = []

    def u(self, v, n):
        self.s += [v >> i & 1 for i in range(n - 1, -1, -1)]

    def ue(self, v):
        n = (v + 1).bit_length()
        self.u(v + 1, 2 * n - 1)

    def se(self, v):
        self.ue(2 * v - 1 if v > 0 else -2 * v)

    def te(self, v, most):
        """A number up to `most`: one bit, upside down, if that is 1."""
        if most == 1:
            self.u(1 - v, 1)
        elif most > 1:
            self.ue(v)

    def align(self, bit):
        while len(self.s) % 8:
            self.s.append(bit)

    def unit(self, head):
        self.s.append(1)
        self.align(0)
        raw = bytes(int("".join(map(str, self.s[i:i + 8])), 2) for i in range(0, len(self.s), 8))
        out, zeros = bytearray([head]), 0
        for c in raw:
            if zeros >= 2 and c < 4:
                out.append(3)
                zeros = 0
            out.append(c)
            zeros = zeros + 1 if c == 0 else 0
        return b"\0\0\0\1" + bytes(out)


# which lists the two halves of a square use: types 4 to 21 of B pictures
HALVES = [(1, 1), (2, 2), (1, 2), (2, 1), (1, 3), (2, 3), (3, 1), (3, 2), (3, 3)]
# lists and number of parts of the quarters in B pictures; 0: direct
QUARTERS = [(0, 0), (1, 1), (2, 1), (3, 1), (1, 2), (1, 2), (2, 2), (2, 2), (3, 2), (3, 2), (1, 4), (2, 4), (3, 4)]


class Film:
    def __init__(self, seed):
        r = self.r = random.Random(seed)
        self.w, self.h = r.randint(1, 5), 2 * r.randint(1, 3)
        self.mixed = r.random() < 0.5            # frames may mix both kinds of rows
        self.most = r.randint(1, 4)              # frames kept as references
        # Temporal prediction needs all pictures that another one referred to
        self.temporal = r.random() < 0.35
        if self.temporal:
            self.most = 4
        self.bipred = r.randint(0, 2)
        self.weights = r.random() < 0.4
        self.qp = r.randint(20, 48)
        self.far = r.choice([3, 12, 40])
        self.fields = r.choice([0.5, 0.8, 1.0])
        self.out = b""
        self.refs = []                           # [frame number, its long-term number or None]
        self.idr = 0
        self.heads()

    def heads(self):
        b = Bits()
        b.u(77, 8), b.u(0, 8), b.u(40, 8), b.ue(0)
        b.ue(4), b.ue(0), b.ue(4)                # numbers of 8 bits for frames, and for their order
        b.ue(self.most), b.u(0, 1), b.ue(self.w - 1), b.ue(self.h // 2 - 1)
        b.u(0, 1), b.u(self.mixed, 1), b.u(1, 1), b.u(0, 1)
        b.u(1, 1)                                # how many pictures are out of order at most
        b.u(0, 1), b.u(0, 1), b.u(0, 1), b.u(0, 1), b.u(0, 1), b.u(0, 1), b.u(0, 1), b.u(0, 1), b.u(1, 1)
        b.u(1, 1), b.ue(0), b.ue(0), b.ue(12), b.ue(12), b.ue(4), b.ue(4)
        self.out += b.unit(0x67)
        b = Bits()
        b.ue(0), b.ue(0), b.u(0, 1), b.u(1, 1), b.ue(0), b.ue(0), b.ue(0)
        b.u(self.weights, 1), b.u(self.bipred, 2), b.se(self.qp - 26), b.se(0), b.se(self.r.randint(-6, 6))
        b.u(1, 1), b.u(0, 1), b.u(0, 1)
        self.out += b.unit(0x68)

    # --- a film: which picture comes when ---

    def make(self):
        r = self.r
        shown = 0
        self.number = 0
        for part in range(r.choice([1, 1, 2])):
            self.refs, self.number, shown = [], 0, 0
            self.frame("I", 0, True, True)
            frames = r.randint(3, 6)
            while frames > 0:
                between = r.choice([0, 0, 1, 2])
                if self.temporal and len(self.refs) + 1 + between > 4:
                    break
                shown += between + 1
                self.frame(r.choice("PPPB"), shown, r.random() < 0.9 or between > 0, False)
                order = list(range(shown - between, shown))
                r.shuffle(order)
                for at in order:
                    self.frame(r.choice("BBBP"), at, r.random() < 0.3, False)
                frames -= 1 + between
            self.idr += 1
        return self.out

    def frame(self, kind, at, kept, idr):
        r = self.r
        first = 1 if r.random() < 0.3 else 0     # which field comes first
        if r.random() >= self.fields:
            self.picture(kind, at, kept, idr, None, first)
        else:
            self.picture(kind, at, kept, idr, first, first)
            again = "P" if idr and r.random() < 0.7 else kind
            # ffmpeg 6.1 does not find the movement in the first field of the same frame, which may be
            # what direct prediction asks for
            if again == "B" and (kept or r.random() < 0.2):
                again = "P"
            self.picture(again, at, kept, False, 1 - first, first)
        if kept:
            if self.new:
                self.refs.append([self.number, None])
            self.number += 1

    # --- one picture: a frame, or the field `field` (0: the upper) ---

    def picture(self, kind, at, kept, idr, field, first):
        r = self.r
        second = field is not None and field != first
        self.field, self.kept, self.kind, self.is_idr = field, kept, kind, idr
        self.mix = self.mixed and field is None
        self.now = 2 * self.number + 1 if field is not None else self.number
        # what can be referred to: [number, is it a long-term one]
        there = []
        for number, long in self.refs:
            if field is None:
                there.append((long, True) if long is not None else (number, False))
            else:
                there += [(2 * long + k, True) if long is not None else (2 * number + k, False) for k in (0, 1)]
        if second and kept:
            there.append((2 * self.number, False))
        self.there = there
        # the first one of a frame that stays pushes out an old one, or says itself what goes
        orders = None
        if not second:
            self.new = kept
            if kept and not idr:
                orders = self.marks()
        rows = self.h if field is None else self.h // 2
        many = self.w * (rows // 2 if self.mix else rows)
        cuts = [0, many]
        if r.random() < 0.4 and many > 1:
            cuts = [0, r.randint(1, many - 1), many]
        # squares that are written as they are, or guessed from their neighbours: not both in one picture
        self.plain = kind == "I" or r.random() < 0.5
        for a, b in zip(cuts, cuts[1:]):
            self.slice(a, b, at, first, orders)

    def marks(self):
        """What happens with the references: none for the usual way."""
        r = self.r
        if self.temporal or not self.refs or r.random() < 0.6:
            if len(self.refs) >= self.most:
                # the oldest one that is not a long-term one
                short = [x for x in self.refs if x[1] is None]
                if short:
                    self.refs.remove(short[0])
                    return None
                orders = []
                self.drop(self.refs[0], orders)
                return orders
            return None
        orders = []
        short = [x for x in self.refs if x[1] is None]
        if short and r.random() < 0.6:
            x = r.choice(short)
            orders.append((4, 3))
            where = r.randint(0, 2)
            self.refs = [y for y in self.refs if y[1] is None or y[1] != where]
            for n in self.numbers(x):
                orders.append((3, self.now - n - 1, where))
            x[1] = where
        while len(self.refs) >= self.most or self.refs and r.random() < 0.2:
            self.drop(r.choice(self.refs), orders)
        return orders

    def numbers(self, x):
        n = x[0] if x[1] is None else x[1]
        if self.field is None:
            return [n]
        return self.r.sample([2 * n, 2 * n + 1], 2)

    def drop(self, x, orders):
        for n in self.numbers(x):
            orders.append((1, self.now - n - 1) if x[1] is None else (2, n))
        self.refs.remove(x)

    # --- a slice ---

    def slice(self, start, end, at, first, orders):
        r = self.r
        kind = self.kind
        b = Bits()
        b.ue(start), b.ue({"P": 0, "B": 1, "I": 2}[kind]), b.ue(0), b.u(self.number, 8)
        b.u(self.field is not None, 1)
        if self.field is not None:
            b.u(self.field, 1)
        if self.is_idr:
            b.ue(self.idr & 1)
        # the field that comes first is shown first
        if self.field is not None:
            b.u(2 * at + (self.field != first) & 255, 8)
        else:
            b.u(2 * at + first & 255, 8), b.se(-1 if first else 1)
        self.active = [1, 1]
        if kind == "B":
            self.spatial = not self.temporal or r.random() < 0.3
            b.u(self.spatial, 1)
        if kind != "I":
            lists = 1 if kind == "P" else 2
            for i in range(lists):
                self.active[i] = len(self.there) if self.temporal else r.randint(1, len(self.there))
            b.u(1, 1)
            for i in range(lists):
                b.ue(self.active[i] - 1)
            for i in range(lists):
                change = not self.temporal and r.random() < 0.4
                b.u(change, 1)
                if change:
                    guess, all_ = self.now, 512 if self.field is not None else 256
                    for k in range(r.randint(1, self.active[i])):
                        n, long = r.choice(self.there)
                        if long:
                            b.ue(2), b.ue(n)
                            continue
                        d = n - guess
                        b.ue(1 if d > 0 else 0), b.ue((abs(d) or all_) - 1)
                        guess = n
                    b.ue(3)
            if kind == "P" and self.weights or kind == "B" and self.bipred == 1:
                fine, fine2 = r.randint(0, 6), r.randint(0, 6)
                b.ue(fine), b.ue(fine2)
                for i in range(lists):
                    for k in range(self.active[i]):
                        for planes, shift in ((1, fine), (2, fine2)):
                            own = r.random() < 0.5
                            b.u(own, 1)
                            for q in range(planes if own else 0):
                                b.se(max(-60, min(60, (1 << shift) + r.randint(-9, 9)))), b.se(r.randint(-20, 20))
        if self.kept:
            if self.is_idr:
                b.u(0, 1), b.u(0, 1)
            else:
                b.u(orders is not None, 1)
                for order in orders or []:
                    for v in order:
                        b.ue(v)
                if orders is not None:
                    b.ue(0)
        b.se(r.randint(-3, 3))
        off = r.choice([0, 0, 0, 0, 1, 2])
        b.ue(off)
        if off != 1:
            b.se(r.randint(-3, 6)), b.se(r.randint(-3, 6))
        self.squares(b, start, end)
        self.out += b.unit((r.randint(1, 3) if self.kept else 0) << 5 | (5 if self.is_idr else 1))

    def squares(self, b, start, end):
        r = self.r
        if self.mix:
            start, end = 2 * start, 2 * end
        skipped = 0
        skips = r.choice([0.1, 0.3, 0.7])
        for n in range(start, end):
            if self.kind != "I":
                if r.random() < skips:
                    skipped += 1
                    continue
                b.ue(skipped)
            if self.mix and (n % 2 == 0 or skipped):
                self.rows = r.randint(0, 1)
                b.u(self.rows, 1)
            skipped = 0
            self.square(b)
        if skipped:
            b.ue(skipped)

    def square(self, b):
        r = self.r
        front = {"I": 0, "P": 5, "B": 23}[self.kind]
        if self.kind == "I" or r.random() < 0.12:
            if self.plain:
                b.ue(front + 25)
                b.align(0)
                low = r.randint(0, 150)
                for i in range(384):
                    b.u(low + r.randint(0, 100), 8)
            else:
                # the mean of what is around it, and nothing else
                b.ue(front + 3), b.ue(0), b.se(r.randint(-3, 3)), b.u(1, 1)
            return
        if self.kind == "P":
            kind = r.randint(0, 4)
            if kind < 3:
                b.ue(kind)
                self.parts(b, [1] * (1 if kind == 0 else 2))
            else:
                b.ue(kind)
                subs = [r.randint(0, 3) for i in range(4)]
                for s in subs:
                    b.ue(s)
                self.quarters(b, [(1, [1, 2, 2, 4][s]) for s in subs], kind == 4)
        else:
            kind = r.randint(0, 22)
            b.ue(kind)
            if kind == 22:
                subs = [r.randint(0, 12) for i in range(4)]
                for s in subs:
                    b.ue(s)
                self.quarters(b, [QUARTERS[s] for s in subs], False)
            elif kind > 3:
                self.parts(b, HALVES[(kind - 4) // 2])
            elif kind > 0:
                self.parts(b, [kind])
        b.ue(0)                                  # there is no difference

    def numbers_of(self, b, i, times):
        """A reference for each part: twice as many for squares of a field in a frame."""
        most = self.active[i] * (2 if self.mix and self.rows else 1) - 1
        for k in range(times):
            b.te(self.r.randint(0, most), most)

    def moves(self, b, times):
        for k in range(2 * times):
            b.se(self.r.randint(-self.far, self.far))

    def parts(self, b, uses):
        for i in (0, 1):
            self.numbers_of(b, i, sum(u >> i & 1 for u in uses))
        for i in (0, 1):
            self.moves(b, sum(u >> i & 1 for u in uses))

    def quarters(self, b, subs, first):
        for i in (0, 1):
            if not first:
                self.numbers_of(b, i, sum(u >> i & 1 for u, n in subs))
        for i in (0, 1):
            self.moves(b, sum(n for u, n in subs if u >> i & 1))


def main():
    folder, first, last = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    for seed in range(first, last + 1):
        with open(f"{folder}/{seed}.264", "wb") as f:
            f.write(Film(seed).make())


if __name__ == "__main__":
    main()
