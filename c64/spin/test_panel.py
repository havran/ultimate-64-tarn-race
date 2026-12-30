"""python3 spin/test_panel.py [--ntsc] [--old CRT LABELS]: the end of the picture and the panel in VICE, with each fine scrolling y (written over that of the program), and with the interrupt "black" (show.asm) later
and later, as if something had stopped the CPU: the panel must begin at the same line in every case (the VIC leaves out a row of characters if $d011 changes in a wrong line), and without a delay nothing of the
picture may be seen from line BLACK_AT on. Run it after each change of the interrupts"""
import collections
import os
import re
import struct
import sys

import look
import emu
import vice

WAIT = 0x4300                           # free in the program
BLACK_AT = 176                          # show.asm
UPPER = 20 if "--ntsc" in sys.argv else 1  # the raster line of the first line in the pictures of VICE


def picture(v):
    v.send(0x84, b"\1\0")
    b = v.answer(0x84)[1]
    w, h = struct.unpack("<HH", b[4:8])
    x, = struct.unpack("<H", b[8:10])
    return w, h, x, b[-w * h:]


if __name__ == "__main__":
    ntsc = "--ntsc" in sys.argv
    crt, names = os.path.join(emu.ROOT, "build", "spin.crt"), os.path.join(emu.ROOT, "build", "spin.lbl")
    if "--old" in sys.argv:
        crt, names = sys.argv[sys.argv.index("--old") + 1:][:2]
    n = {m[1]: int(m[3], 16 if m[2] else 10) for m in re.finditer(r"^(\w+)\s*=\s*(\$?)([0-9a-f]+)\s*$", open(names).read(), re.M)}
    with emu.Vice(crt, ntsc=ntsc, cycles=3 * 10 ** 9) as v:
        ids = vice.ids_of(v)

        def pc(address):
            v.send(0x32, b"\0" + (1).to_bytes(2, "little") + bytes((3, ids["PC"])) + address.to_bytes(2, "little"))
            v.answer(0x31)
        v.run_to(n["title"])
        v.write(n["track"], [0])
        pc(n["again"])
        v.run_to(n["main"])
        v.write(n["timer"], [1])
        for _ in range(20):
            v.run_to(n["next_one"])
        # "next_one" puts the address of "black" into the vector: that of a small loop instead, 5 cycles for each count
        code = v.read(n["next_one"], 400)
        low, high = bytes((0xa9, n["black"] & 255)), bytes((0xa9, n["black"] >> 8))
        assert code.count(low) == 1 and code.count(high) >= 1, "irq_to in next_one looks different"
        at_low, at_high = code.index(low) + 1, code.index(high, code.index(low)) + 1

        def frame(y, wait):
            v.write(n["next_one"] + at_low, [(WAIT if wait else n["black"]) & 255])
            v.write(n["next_one"] + at_high, [(WAIT if wait else n["black"]) >> 8])
            v.write(WAIT, [0x48, 0x8a, 0x48, 0xa2, max(1, wait), 0xca, 0xd0, 0xfd, 0x68, 0xaa, 0x68, 0x4c, n["black"] & 255, n["black"] >> 8])
            v.write(n["now_d011"], [0x10 + y])          # we are at the beginning of "next_one"
            v.run_to(n["next_one"])
            w, h, x, d = picture(v)
            top = next((q for q in range(198, h + UPPER) if any(d[(q - UPPER) * w + x + i] & 15 == 15 for i in range(10, 40))), None)     # the word LAP is light grey
            # the ground, that is more than half of a line: a sprite is seen for a line longer, its picture was read before
            seen = [q for q in range(BLACK_AT - 2, BLACK_AT + 8) if sum(d[(q - UPPER) * w + x + i] & 15 > 0 for i in range(320)) > 160]
            return top, seen
        line = collections.Counter(frame(3, 0)[0] for _ in range(5)).most_common(1)[0][0]
        wrong, last = collections.Counter(), collections.Counter()
        for y in range(8):
            for wait in [0] * 40 + list(range(1, 110)):
                top, seen = frame(y, wait)
                wrong[y, "in time" if wait == 0 else "late"] += top != line
                if wait == 0:
                    last[y, max(seen, default=None)] += 1
        print("NTSC" if ntsc else "PAL", "the panel begins at line", line, "; in another one:", {k: c for k, c in wrong.items() if c} or "never", "of 40 in time, 109 late for each scrolling")
        print("   the last line of the picture (scrolling, line): how often", dict(last))
        sys.exit(sum(wrong.values()) > 0 or any(y and at and at >= BLACK_AT for y, at in last))       # y = 0 is never used: view.asm, found
