"""python3 ring/images.py: all sprites of the 3D race for a plain C64, from the pictures of the race for 64 MHz (../tools/gen.py: craft_picture, ../tools/scenery.py); build/ring/look_images_N.png

A sprite is 12 double points wide, 21 lines high, multicolour: black, white and its own colour. The picture of a thing depends on how far it is: 16 classes, 4 for each half of the distance (DISTANCE);
where it is too big for one sprite the picture of half the size is shown twice as large. sheet(i) -> the images of track i, 64 bytes each, and the tables that say which one is which. The number of an image
is one byte. The program keeps those that it needs in the memory (sprites.asm), the others stay in the cartridge."""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOP = os.path.dirname(os.path.dirname(HERE))
CLASSES, NEAREST = 16, 25                               # texels where the first class begins
DISTANCE = [NEAREST * 2 ** ((c + .5) / 4) for c in range(CLASSES)]
FOCUS = 192
CELL = .75                                              # texels, of a thing beside the road
NONE, BLACK, OWN, WHITE = range(4)
VIEWS = (0, 13, 28, 80, 150)                            # of a hovercraft, to the right; the others are turned round
FAR_VIEWS = 11                                          # from this class on all rivals are seen from behind

import importlib.util


def load(name, path):
    """../tools has modules with the same names as tools"""
    old = {k: sys.modules.pop(k) for k in ("gen", "tracks", "scenery", "craft", "tree", "title", "font") if k in sys.modules}
    sys.path.insert(0, os.path.join(TOP, "tools"))
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    sys.path.pop(0)
    for k in ("gen", "tracks", "scenery", "craft", "tree", "title", "font"):
        sys.modules.pop(k, None)
    sys.modules.update(old)
    return m


big = load("gen_3d", os.path.join(TOP, "tools", "gen.py"))
scenery = load("scenery_3d", os.path.join(TOP, "tools", "scenery.py"))

# colours of ../tools/gen.py -> ours
RIVAL = {None: NONE, 0: NONE, big.INK: BLACK, big.WHITE: WHITE, big.AQUA: WHITE, big.VIOLET: BLACK, big.PINK: WHITE, big.ICE: WHITE, big.ICE2: WHITE, big.ROAD: BLACK, big.ROAD2: BLACK,
         big.RED: OWN, big.ORANGE: OWN, big.YELLOW: OWN, big.BLUE: BLACK, big.SKY: BLACK, big.TEAL: OWN}
# we have two sprites on each other: the upper one (orange) and the lower one (yellow)
LOWER = {**RIVAL, big.YELLOW: OWN, big.AQUA: WHITE, big.BLUE: BLACK, big.VIOLET: BLACK, big.RED: NONE, big.ORANGE: NONE, big.PINK: WHITE}
UPPER = {None: NONE, big.RED: OWN, big.ORANGE: OWN}
# letters of scenery.py -> ours, and the colour of the sprite
THINGS = {"box": (dict(K=BLACK, Y=OWN, P=BLACK, W=WHITE), 7), "mine": (dict(K=BLACK, R=OWN, O=WHITE), 2), "lit": (dict(K=BLACK, W=WHITE, R=WHITE, O=OWN), 2), "shot": (dict(K=BLACK, R=OWN, Y=WHITE), 2),
          "arrows": (dict(K=BLACK, W=WHITE, R=OWN), 2), "flag": (dict(K=BLACK, W=WHITE, Y=OWN, G=OWN), 7),
          "crystals": (dict(A=OWN, W=WHITE, S=OWN, i=WHITE), 3), "snowman": (dict(K=BLACK, W=WHITE, i=WHITE, O=OWN, R=OWN), 2), "buoy": (dict(K=BLACK, Y=OWN, R=OWN, W=WHITE, A=NONE), 2),
          "lamp": (dict(Y=OWN, W=WHITE, K=BLACK), 7), "beacon": (dict(P=OWN, W=WHITE, K=BLACK, A=OWN), 10), "barrier": (dict(K=BLACK, W=WHITE, R=OWN), 2),
          "rocks": (dict(V=BLACK, O=OWN, S=WHITE, i=OWN), 8), "vent": (dict(O=OWN, Y=WHITE, W=WHITE, K=BLACK, R=OWN, g=BLACK, G=BLACK), 8), "pipes": (dict(K=BLACK, G=OWN, W=WHITE, g=OWN), 15),
          "slab": (dict(V=BLACK, S=WHITE, A=OWN, T=OWN, W=WHITE), 14), "fin": (dict(K=BLACK, G=WHITE, W=WHITE, R=OWN, g=OWN), 2), "post": (dict(K=BLACK, R=OWN, W=WHITE), 2)}
DIGITS = """.XX. XXXX XXXX X..X XXXX XXXX XXXX XXXX
XXX. ...X ...X X..X X... X... ...X X..X
.XX. ...X ...X X..X X... X... ...X X..X
.XX. XXXX XXXX XXXX XXXX XXXX ...X XXXX
.XX. X... ...X ...X ...X X..X ...X X..X
.XX. X... ...X ...X ...X X..X ...X X..X
XXXX XXXX XXXX ...X XXXX XXXX ...X XXXX"""


def shrink(rows, wide, high, whole):
    """rows of our four values, points as wide as high -> wide x high double points; "whole": so many double points are 12 of the sprite"""
    H, W = len(rows), len(rows[0])
    out = []
    for y in range(high):
        line = []
        for x in range(wide):
            n = [0] * 4
            y0, y1, x0, x1 = y * H / high, (y + 1) * H / high, x * W / wide, (x + 1) * W / wide
            for yy in range(int(y0), min(H, math.ceil(y1 - 1e-9))):
                for xx in range(int(x0), min(W, math.ceil(x1 - 1e-9))):
                    n[rows[yy][xx]] += (min(y1, yy + 1) - max(y0, yy)) * (min(x1, xx + 1) - max(x0, xx))
            if n[NONE] * 2 > sum(n):
                line.append(NONE)
                continue
            n[NONE] = 0
            if wide < 9:
                n[BLACK] *= .55                         # a small one would be only its outline
            line.append(max(range(4), key=lambda k: (n[k], k == OWN)))
        if not any(line):                               # a pole is thinner than a point: it must not have holes
            y0, y1 = y * H / high, (y + 1) * H / high
            part = [rows[yy] for yy in range(int(y0), min(H, math.ceil(y1 - 1e-9)))]
            seen = [(x * wide // W, r[x]) for r in part for x in range(W) if r[x]]
            if len(seen) * 2 >= len(part):
                x = max(range(wide), key=lambda x: sum(s[0] == x for s in seen))
                line[x] = max(range(1, 4), key=lambda k: (sum(s == (x, k) for s in seen), k == OWN))
        out.append(line)
    return out


def cut(rows):
    ys = [y for y, r in enumerate(rows) if any(r)]
    xs = [x for r in rows for x, c in enumerate(r) if c]
    return [r[min(xs):max(xs) + 1] for r in rows[ys[0]:ys[-1] + 1]]


def bytes_of(rows, bottom=True):
    """up to 12 x 21 points, in the middle, at the bottom"""
    w = len(rows[0])
    left = (12 - w) // 2
    full = [[0] * left + r + [0] * (12 - w - left) for r in rows]
    full = [[0] * 12 for _ in range(21 - len(full))] + full if bottom else full + [[0] * 12 for _ in range(21 - len(full))]
    return bytes(sum(r[k + i] << 6 - 2 * i for i in range(4)) for r in full for k in (0, 4, 8)) + b"\0"


def sizes(texels_w, texels_h):
    """-> the first class whose picture fits into a sprite"""
    return next(c for c in range(CLASSES) if texels_w * FOCUS / DISTANCE[c] <= 24.6 and texels_h * FOCUS / DISTANCE[c] <= 21.6)


def at_class(rows, texels_w, texels_h, c):
    k = FOCUS / DISTANCE[c]
    return shrink(rows, min(12, max(1, round(texels_w * k / 2))), min(21, max(2, round(texels_h * k))), 12)


CRAFT = 7.9 / 40                                        # texels for a point of craft_picture: 38 points at 40 texels are the 40 points that it is wide


def craft_views():
    """-> 9 pictures as rows of colours of gen.py: straight on, to the right, and the same turned round"""
    right = [big.craft_picture(a) for a in VIEWS]
    left = [[r[::-1] for r in p] for p in right[1:]]
    return right + left


# The lower half of our hovercraft with sparks (a drift; snow and water fly up) and with flames (a boost), two pictures of each that follow each other: ../../src/sparks.asm. Column and line of a spark, two lines high
SPARKS = [(1, 12), (3, 15), (0, 17), (4, 18), (2, 19), (21, 13), (23, 15), (20, 17), (22, 18), (19, 19)], [(2, 13), (0, 14), (3, 17), (1, 19), (4, 16), (22, 12), (20, 15), (23, 18), (21, 19), (19, 17)]
FLAMES = [(6, 7), (14, 5)], [(6, 5), (14, 7)]           # column, how long
EFFECTS = 192                                           # the number of the first one: view * 8 + 4 for the flames + 2 for the second picture + 1 for the right half. Views 0 to 7


def effects():
    out = []
    for p in craft_views()[:8]:
        rows = own_rows(p, LOWER)
        for kind in SPARKS, FLAMES:
            for places in kind:
                q = [list(r) for r in rows]
                for k, (x, n) in enumerate(places):
                    if kind is SPARKS:
                        for y in n, min(n + 1, 20):
                            q[y][x] = OWN if k % 5 == 2 else WHITE
                    else:
                        for y in range(n):
                            q[14 + y][x:x + 4] = [OWN, WHITE, WHITE, OWN] if y < n - 2 else [OWN] * 4 if y < n - 1 else [q[14 + y][x], OWN, OWN, q[14 + y][x + 3]]
                out += [bytes_of([r[x:x + 12] for r in q]) for x in (0, 12)]
    return out


def own_rows(p, table):
    """48 x 21 points"""
    used = [y for y, r in enumerate(p) if any(r)]
    rows = p[used[-1] - 20:used[-1] + 1] if len(used) > 21 else [[None] * 64 for _ in range(21 - len(used))] + p[used[0]:used[-1] + 1]
    return [[table.get(c, NONE) for c in r[8:56:2]] for r in rows]


def sheet(i, name=None):
    images, first, base, colours, kinds = [], [], [], [], {}

    def add(kind, rows, tw, th, colour, last=CLASSES):
        c0 = sizes(tw, th)
        kinds[kind] = len(first)
        first.append(c0)
        base.append(len(images) - c0)
        colours.append(colour)
        for c in range(c0, last):
            images.append(bytes_of(at_class(rows, tw, th, c)))
    views = craft_views()
    own = len(images)
    for p in views:                                     # left and right, the upper sprites and the lower ones
        for table in UPPER, LOWER:
            q = own_rows(p, table)
            for x in 0, 12:
                images.append(bytes_of([r[x:x + 12] for r in q]))
    digits = len(images)
    for d in range(8):
        rows = [r.split()[d] for r in DIGITS.split("\n")]
        images.append(bytes_of([[WHITE if c == "X" else NONE for c in r for _ in range(2)] for r in rows for _ in range(3)]))
    for v, p in enumerate(views):
        rows = cut([[RIVAL[c] for c in r] for r in p])
        add("rival_%d" % v, rows, len(rows[0]) * CRAFT, len(rows) * CRAFT, 0, CLASSES if v == 0 else FAR_VIEWS)
    names = ["box", "mine", "lit", "shot", "arrows", "left", "flag"] + [n for n, _ in scenery.THEMES[big.tracks.TRACKS[i]["name"]]]
    for n in names:
        source = scenery.PICTURES["arrows" if n == "left" else n]
        letters, colour = THINGS["arrows" if n == "left" else n]
        rows = [[letters[c] if c != "." else NONE for c in r] for r in source]
        if n == "left":
            rows = [r[::-1] for r in rows]
        add(n, rows, len(rows[0]) * CELL, len(rows) * CELL, colour)
    assert len(images) <= EFFECTS, len(images)
    return dict(images=images, first=first, base=base, colours=colours, kinds=kinds, own=own, digits=digits, names=names, theme=base[-3] + first[-3])


def picture(path, s):
    """all of them, 32 in a row, on the grey of the road"""
    PAL = [(0, 0, 0), (255, 255, 255), (129, 51, 56), (117, 206, 200), (142, 60, 151), (86, 172, 77), (46, 44, 155), (237, 241, 113), (142, 80, 41), (85, 56, 0), (196, 108, 113), (74, 74, 74), (123, 123, 123),
           (169, 255, 159), (112, 109, 235), (178, 178, 178)]
    of = [1] * len(s["images"])
    for k, (c0, b) in enumerate(zip(s["first"], s["base"])):
        for c in range(c0, CLASSES):
            if b + c < len(of) and (k + 1 == len(s["first"]) or b + c < s["base"][k + 1] + s["first"][k + 1]):
                of[b + c] = s["colours"][k] or 5
    for k in range(s["own"], s["digits"]):
        of[k] = 8 if (k - s["own"]) % 4 < 2 else 7
    of[EFFECTS:] = [7] * len(of[EFFECTS:])
    rows = [[(100, 100, 120)] * (32 * 26) for _ in range(23 * (len(of) + 31 >> 5))]
    for n, b in enumerate(s["images"]):
        for y in range(21):
            for x in range(12):
                c = b[y * 3 + x // 4] >> 6 - 2 * (x % 4) & 3
                p = [PAL[11], PAL[0], PAL[of[n]], PAL[1]][c]
                for q in 0, 1:
                    rows[n // 32 * 23 + y + 1][n % 32 * 26 + 1 + x * 2 + q] = p
    save(path, rows, 2)


def save(path, rows, zoom=1):
    import struct
    import zlib
    rows = [bytes(v for p in r for _ in range(zoom) for v in p) for r in rows for _ in range(zoom)]
    chunk = lambda k, b: struct.pack(">I", len(b)) + k + b + struct.pack(">I", zlib.crc32(k + b))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", len(rows[0]) // 3, len(rows), 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(b"".join(b"\0" + r for r in rows))) + chunk(b"IEND", b""))


if __name__ == "__main__":
    out = os.path.join(os.path.dirname(HERE), "build", "ring")
    os.makedirs(out, exist_ok=True)
    for i in range(4):
        s = sheet(i)
        print(big.tracks.TRACKS[i]["name"], len(s["images"]), "images", dict(zip(s["kinds"], s["first"])))
        s["images"] = s["images"].copy() + [bytes(64)] * (EFFECTS - len(s["images"])) + effects()
        picture(os.path.join(out, "look_images_%d.png" % (i + 1)), s)
