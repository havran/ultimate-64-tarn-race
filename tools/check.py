"""python3 tools/check.py [--ntsc]: compares the ground in ue2emu with an exact model, at some places and angles. The program stands at the finish
(state 3), so the picture stays the same while it is read. A point is wrong when none of the texels less than .6 beside the exact one has its colour."""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu

ROOT = emu.ROOT
tiles = open(ROOT + "/build/tiles.bin", "rb").read()
world = open(ROOT + "/build/map.bin", "rb").read()
kinds = open(ROOT + "/build/types.bin", "rb").read()
label = emu.labels("race_emu")
LOOK = range(8, 79, 3)


def texel(u, v):
    u, v = math.floor(u) & 1023, math.floor(v) & 1023
    t = world[v // 16 * 64 + u // 16]
    return kinds[tiles[(kinds[256 + t + v // 256 * 256] - 35) * 256 + v % 16 * 16 + u % 16] + kinds[1280 + t + v // 256 * 256]]


rnd, worst = random.Random(1), 0
with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
    write = lambda name, data: u.ask("PUT", "machine:writemem?address=%04x&data=%s" % (label[name], bytes(data).hex()))
    u.run("race_emu")
    u.cmd("wait 6000")
    write("total", [0, 9])                 # or GO stands in the picture
    write("state", [3])
    u.cmd("wait 300")
    write("obj_x", [0] * 13)                # no boxes in the picture
    write("obj_y", [0] * 13)
    for turn in range(9):
        angle = turn * 7919 % 65536
        for name in "course", "yaw", "look", "course", "look":
            write(name, [angle & 255, angle >> 8])
        write("pos_x", [0, rnd.randrange(256), rnd.randrange(40, 216)])
        write("pos_y", [0, rnd.randrange(256), rnd.randrange(40, 216)])
        u.cmd("wait 1500")
        get = lambda name, n: int.from_bytes(u.read(label[name], n), "little")
        w, x, y = get("look", 2) * math.pi / 32768, get("pos_x", 3) / 16384, get("pos_y", 3) / 16384
        x, y = x - 40 * math.sin(w), y + 40 * math.cos(w)
        bad = 0
        for c in range(0, 160, 5):
            column = u.read((0x40 + c if c < 144 else 0xe0 + c - 144) * 256, 79)
            for i in LOOK:
                s, a = 48 / (i + 8 if i < 48 else (i & ~1) + 8.5), c - 79.5
                far = max(.6, s)
                q = [texel(x + 96 * s * math.sin(w) + a * s * math.cos(w) + e, y - 96 * s * math.cos(w) + a * s * math.sin(w) + f)
                     for e in (0, far, -far) for f in (0, far, -far)]
                bad += column[i] not in q and not (c < 16 and 6 <= i < 41)       # there stands the number of our place
        worst = max(worst, bad)
        print("angle %5.1f at %4d,%4d: %d of %d wrong" % (w * 180 / math.pi, x, y, bad, 32 * len(LOOK)))
sys.exit(worst > 12)
