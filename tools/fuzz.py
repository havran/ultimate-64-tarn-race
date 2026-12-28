"""python3 tools/fuzz.py [pictures]: draws pictures with everybody at random places in the simulator (tools/sim.c; tools/profile.py make first) and looks
whether each one ends, how long the slowest takes, and that nothing is written outside of the picture, the variables and the places in the code that change."""
import os
import random
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importlib.util

here = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("profile_c64", os.path.join(here, "profile.py"))
p = importlib.util.module_from_spec(spec)
spec.loader.exec_module(p)
label, rnd = p.label, random.Random(int(sys.argv[2]) if len(sys.argv) > 2 else 1)
count = int(sys.argv[1]) if len(sys.argv) > 1 else 100
names = p.symbols()
places = sorted(names)
pages = [0x40 + c if c < 144 else 0xe0 + c - 144 for c in range(160)]
changed, slowest, bad = {}, {1: 0, 2: 0}, 0
for k in range(count):
    two = k & 1
    scene = "%d%s" % (two + 1, "ab"[k >> 1 & 1])
    before = open(os.path.join(p.BUILD, "scene_%s.bin" % scene), "rb").read()
    more, near = [], rnd.random() < .7
    put = lambda a, v: more.append("%x=%x" % (a, v & 255))
    look = rnd.randrange(65536)
    x, y = rnd.randrange(65536), rnd.randrange(65536)
    if near:                                    # on the road
        q = rnd.randrange(40)
        x, y = before[label["way_x"] + q] * 256 + rnd.randrange(256), before[label["way_y"] + q] * 256 + rnd.randrange(256)
    for who in range(label["ACTORS"]):
        dx, dy = (0, 0) if who == 0 else (rnd.randrange(-9000, 9000) >> rnd.randrange(4), rnd.randrange(-9000, 9000) >> rnd.randrange(4))
        for a, v in ((0, x + dx), (3, y + dy)):
            put(label["pos_x"] + 6 * who + a + 1, v)
            put(label["pos_x"] + 6 * who + a + 2, v >> 8)
        put(label["r_yaw_h"] + who, rnd.randrange(256))
    for i in range(label["OBJECTS"]):
        put(label["obj_x"] + i, (x >> 8) + rnd.randrange(-40, 40))
        put(label["obj_y"] + i, (y >> 8) + rnd.randrange(-40, 40))
        put(label["obj_t"] + i, 0)
    put(label["life"], rnd.randrange(2))
    put(label["life"] + 1, rnd.randrange(2))
    put(label["look"], look)
    put(label["look"] + 1, look >> 8)
    put(label["lift"] + 1, rnd.choice((0, 0, 3, 40, 100)))
    put(label["boost"], rnd.choice((0, 50)))
    put(label["drift"], rnd.choice((0, 1, 255)))
    put(label["surface"], rnd.randrange(3))
    put(label["wrong"], rnd.choice((0, 60)))
    put(label["item"], rnd.randrange(5))
    put(label["speed"] + 1, 100)
    put(label["quad"], 255)
    start = rnd.choice((0, 56, 112, 168) if two else (0, 112))
    put(label["buf_or"], start)
    lines = 54 if two else 110                  # the last two of each view stay black
    try:
        cycles, _ = p.run(scene, more=more)
    except Exception as e:
        print("WRONG: picture", k, scene, type(e).__name__)
        bad += 1
        continue
    slowest[two + 1] = max(slowest[two + 1], cycles[0])
    after = open(os.path.join(p.BUILD, "scene_%s.bin.out" % scene), "rb").read()
    want = bytearray(before)
    for m in more:
        a, v = m.split("=")
        want[int(a, 16)] = int(v, 16)
    for a in range(0x200, 65536):
        if after[a] != want[a]:
            if a >> 8 in pages:
                if not start <= (a & 255) < start + lines:
                    print("WRONG: picture", k, "writes to %04x" % a)
                    bad += 1
                    break
            else:
                changed.setdefault(places[p.bisect.bisect(places, a) - 1], set()).add(a)
print("%d pictures, %d wrong; slowest view: one player %.1f ms, two players %.1f ms (64 MHz, without interrupts)" % (count, bad, slowest[1] / 64000, slowest[2] / 64000))
print("changed outside of the picture:", ", ".join("%s %d" % (names[n], len(a)) for n, a in sorted(changed.items())))
sys.exit(bad > 0)
