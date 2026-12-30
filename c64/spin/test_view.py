"""python3 spin/test_view.py [PLACES [TRACK]]: pictures at places and angles by lot (many near the road, some at the border of the world), drawn by the 6502 code in the simulator (tools/sim.c), against
the model (turn/gen_ram.py): the screen, the scrolling, what is below us, and where the crafts are. Run it after each change of view.asm or things.asm. All four tracks without TRACK"""
import json
import math
import os
import random
import subprocess
import sys

import data
sys.path.insert(0, os.path.join(data.ROOT, "tools"))
import profile                          # the one in tools

g = data.g
OWN, NO_Y = (172, 133), 200              # things.asm


def poses(count, way, rnd):
    out, view = [], 0
    for k in range(count):
        if k % 3:                       # each third one with the same angle as the one before
            view = rnd.randrange(256)
        if k % 8:
            i = rnd.randrange(way["n"])
            x, y = way["x"][i] + rnd.gauss(0, 60), way["y"][i] + rnd.gauss(0, 60)
        else:
            x, y = rnd.uniform(24, 1000), rnd.uniform(24, 1000)
        near = lambda v, by: min(1023.9, max(0, v + rnd.gauss(0, by)))
        out.append(([(round(near(p, by) * 64), round(near(q, by) * 64)) for p, q, by in [(x, y, 0)] + [(x, y, 100)] * 6 + [(x, y, 400)]], view))
    return out


def test(track, count):
    rnd = random.Random(5)
    what, far, boxes = data.world(track - 1)
    for x, y in boxes:
        for q in range(4):
            what[y + q // 2][x + q % 2] = data.BOX
    with open(os.path.join(data.OUT, "track_%d.json" % track)) as f:
        way = json.load(f)
    todo = poses(count, way, rnd)
    text = "\n".join(" ".join("%d %d" % p for p in places) + " %d" % view for places, view in todo)
    got = subprocess.run([profile.simulator(), os.path.join(data.OUT, "memory_%d.bin" % track), os.devnull, "0", "0", "16"] + profile.arguments("spin"), input=text.encode(), stdout=subprocess.PIPE, check=True).stdout
    size = 640 + 4 + 17 + 4
    assert len(got) == size * count
    pictures = ground = craft = seen = 0
    cycles, kinds = [], [data.KINDS.index(data.KIND[c]) for c in range(data.EDGES)]
    mixed = data.KINDS.index("MIXED")
    for k, (places, view) in enumerate(todo):
        d = got[k * size:(k + 1) * size]
        a = view - 64 & 255
        px, py = ((v >> 1) - 16384 for v in places[0])
        u, v, sx, sy = g.anchor(px, py, a)
        sy = max(sy, 1)                 # view.asm: found
        want, _ = g.picture(what, far, TABLE, u, v, a)
        # beyond the left border another page than in the model can come before the row: also sea
        bad = sum(p != q and max(p, q) >= g.ROAD for r in range(16) for p, q in zip(d[r * 40:r * 40 + 39], want[r]))
        if bad or (d[640] & 7, d[641] & 7) != (sx, sy):
            pictures += 1
            if pictures < 4:
                print("at %.1f %.1f, angle %d: %d characters wrong; scrolling %d %d, model %d %d" % (places[0][0] / 64, places[0][1] / 64, a, bad, d[640] & 7, d[641] & 7, sx, sy))
        x, y = (px >> 8) + 64, (py >> 8) + 64
        b = what[y][x]
        if b < 128:
            tile = kinds[b]
            surface = tile if tile < 3 else 0
        else:
            c = ((px & 255) * 7 >> 8) + 7 * ((py & 255) * 7 >> 8)
            s = far[y][x] + g.near[c][b & 31] - g.MIDDLE - g.BIAS
            tile, surface = mixed, (0 if s < 2 else 1) if b < 192 else 1 if s < 0 else 2
        ground += (d[642], d[643]) != (tile, surface)
        w = view * math.pi / 128
        for i in range(1, 8):
            dx, dy = ((p - q) / 64 for p, q in zip(places[i], places[0]))
            x, y = OWN[0] + dx * math.cos(w) + dy * math.sin(w), OWN[1] + (dy * math.cos(w) - dx * math.sin(w)) * g.TILT
            on, sx, sy = d[652 + i] != NO_Y, d[644 + i] + 256 * (d[660] >> i & 1), d[652 + i]
            should = 8 < x < 335 and 36 < y < 172 and max(abs(dx), abs(dy)) < 238
            clear = 10 < x < 333 and 38 < y < 170 and max(abs(dx), abs(dy)) < 236 or not (6 < x < 337 and 34 < y < 174 and max(abs(dx), abs(dy)) < 242)
            seen += should
            if clear and on != should or on and max(abs(sx - x), abs(sy - y)) > 2.5:
                craft += 1
                if craft < 4:
                    print("craft %d at %.1f %.1f: drawn %s at %d %d" % (i, x, y, on, sx, sy))
        cycles.append(int.from_bytes(d[661:665], "little"))
    print("track %d, %d places: %d pictures wrong, %d times another ground, %d of %d crafts wrong; %.0f cycles, at most %d" % (track, count, pictures, ground, craft, seen, sum(cycles) / count, max(cycles)))
    return pictures + ground + craft


if __name__ == "__main__":
    words = [int(w) for w in sys.argv[1:]]
    _, TABLE = data.characters()
    sys.exit(1 if sum([test(t, (words + [1000])[0]) for t in (words[1:] or [1, 2, 3, 4])]) else 0)
