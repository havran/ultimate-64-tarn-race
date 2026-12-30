"""python3 rails/scene.py [TRACK]: writes build/rails/scene.txt for rails/render.rs: the way of the camera, the ground and everything that stands on it, from the tracks of the 3D race (../tools).
Then renders all views, makes the pictures for the page (rails/page.html) and build/rails/look_*.png. All colours are those of the C64."""
import json
import math
import os
import random
import shutil
import struct
import subprocess
import sys
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "build", "rails")
sys.path.insert(0, os.path.join(ROOT, "..", "tools"))
os.makedirs(os.path.join(ROOT, "..", "build"), exist_ok=True)     # "gen" keeps things there
import craft
import gen
import scenery
import tracks
from tree import normal_of, dot

# read from ue2emu with the command $51 of the Command Interface
PALETTE = [bytes.fromhex(c) for c in ("000000 f7f7f7 8d2f34 6ad4cd 9835a4 4cb442 2c29b1 efef5d 984e20 5b3800 d1676d 4a4a4a 7b7b7b 9fef93 6d6aef b2b2b2").split()]
BLACK, WHITE, RED, CYAN, PURPLE, GREEN, BLUE, YELLOW, ORANGE, BROWN, PINK, DARK, GREY, LIME, SKY, SILVER = range(16)
OF_LETTER = dict(zip(scenery.LETTERS[1:], (WHITE, RED, CYAN, PURPLE, SKY, BLUE, YELLOW, ORANGE, BLACK, PINK, DARK, GREY, WHITE, SILVER, SKY)))
STEP = 5.2                      # texels from one view to the next: 25 views a second at 130 texels a second
AHEAD = 90                      # the camera looks at the way so far in front of it
W, H, HORIZON = 208, 128, 40    # points of a view (two of the 320 wide), lines
EYE, FX, FY = 40, 160, 150      # texels, points of 320, lines
CRAFT_W, SIZES, DIRS, NEAR, FAR = 27, 16, 24, 72, 560


def png(path, rows):
    """Rows of palette numbers, 4 bits each"""
    chunk = lambda k, b: struct.pack(">I", len(b)) + k + b + struct.pack(">I", zlib.crc32(k + b))
    data = b"".join(b"\0" + bytes(a << 4 | b for a, b in zip(r[::2], r[1::2])) for r in rows)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", len(rows[0]), len(rows), 4, 3, 0, 0, 0)) + chunk(b"PLTE", b"".join(PALETTE))
                + chunk(b"IDAT", zlib.compress(data, 9)) + chunk(b"IEND", b""))


def on_way(t, name):
    """The tiles of the pads or ramps of a track"""
    curve = tracks.curve(t)
    return gen.on_way(curve, gen.length(curve), t[name])


def scene(t, turn_table):
    """turn_table: for the map that turns (seen from high above): lower things, nothing over the road"""
    rnd = random.Random(4)
    curve = [(x * 16, y * 16) for x, y in tracks.curve(t)]
    ends = [0]
    for a, b in zip(curve, curve[1:] + curve[:1]):
        ends.append(ends[-1] + math.dist(a, b))
    whole = ends[-1]
    n = round(whole / STEP)

    def at(s):
        s %= whole
        lo, hi = 0, len(curve)
        while hi - lo > 1:
            m = (lo + hi) // 2
            lo, hi = (m, hi) if ends[m] <= s else (lo, m)
        k = (s - ends[lo]) / (ends[lo + 1] - ends[lo])
        a, b = curve[lo], curve[(lo + 1) % len(curve)]
        return a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k

    line = min(range(n), key=lambda i: math.dist(at(i * whole / n), (t["line"][0] * 16, t["line"][1] * 16 + 8)))
    first = line * whole / n                            # view 0 is at the line
    way = [at(first + i * whole / n) for i in range(n)]
    looks = []
    for i in range(n):
        a, b = way[i], at(first + i * whole / n + AHEAD)
        looks.append(math.atan2(b[1] - a[1], b[0] - a[0]))
    field = gen.fields(t)
    tris, boards, taken = [], [], []

    def face(points, colour):
        for i in range(1, len(points) - 1):
            tris.append((colour, points[0], points[i], points[i + 1]))

    def ice(x, y, r, h, sides=5, tones=(WHITE, CYAN, SKY, BLUE)):
        """A crystal of ice: a crooked pyramid with a shoulder"""
        turn, lean = rnd.uniform(0, 6), (rnd.uniform(-.2, .2) * r, rnd.uniform(-.2, .2) * r)
        ring = [(x + r * math.cos(turn + i * 2 * math.pi / sides), y + r * math.sin(turn + i * 2 * math.pi / sides)) for i in range(sides)]
        up = [(x + (a - x) * .62 + lean[0] * .5, y + (b - y) * .62 + lean[1] * .5, h * rnd.uniform(.5, .66)) for a, b in ring]
        top = (x + lean[0], y + lean[1], h)
        for i in range(sides):
            j = (i + 1) % sides
            w = turn + (i + .5) * 2 * math.pi / sides
            light = math.cos(w - 3.9)
            c = tones[0 if light > .45 else 1 if light > -.1 else 2 if light > -.7 else 3]
            face([(*ring[i], 0), (*ring[j], 0), up[j], up[i]], c)
            face([up[i], up[j], top], tones[max(0, tones.index(c) - 1)])

    def block(x, y, dx, dy, half, deep, low, high, tones):
        """A box across the road: its middle, the direction of the road, half of its width and depth, from low to high"""
        c = [(x + s * half * -dy + q * deep * dx, y + s * half * dx + q * deep * dy) for s, q in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for i in range(4):
            j = (i + 1) % 4
            face([(*c[i], low), (*c[j], low), (*c[j], high), (*c[i], high)], tones[i % 2])
        face([(*p, high) for p in c], tones[2])
        face([(*p, low) for p in c], tones[1])

    def side(i, off):
        (ax, ay), (bx, by) = way[(i - 2) % n], way[(i + 2) % n]
        d = math.dist((ax, ay), (bx, by))
        dx, dy = (bx - ax) / d, (by - ay) / d
        return way[i % n][0] - dy * off, way[i % n][1] + dx * off, dx, dy

    half = t["half"] * 16
    # the line: a gate with a checked beam
    x, y, dx, dy = side(1, 0)
    for s in -1, 1:
        block(x - dy * s * (half + 9), y + dx * s * (half + 9), dx, dy, 4, 4, 0, 30 if turn_table else 62, (ORANGE, RED, YELLOW))
    for k in range(0 if turn_table else 18):
        for q in range(2):
            u = (k - 8.5) * (2 * half + 26) / 18
            block(x - dy * u, y + dx * u, dx, dy, (half + 13) / 18, 3, 48 + 8 * q, 56 + 8 * q, (WHITE, SILVER, WHITE) if (k + q) % 2 else (BLACK, DARK, BLACK))
    # arches of ice: one drives through a gallery
    start = round(n * .3)
    for k in range(0 if turn_table else 9):
        x, y, dx, dy = side(start + 5 * k, 0)
        points = [(half + 16, 0), (half + 13, 34), (half - 4, 60), (half - 30, 74)]
        outer = [(half + 30, 0), (half + 27, 42), (half + 6, 74), (half - 30, 90)]
        at_ = lambda u, z, q: (x - dy * u + dx * q, y + dx * u + dy * q, z)
        for s in -1, 1:
            for (a, za), (b, zb), (c, zc), (d, zd), tone in zip(points, points[1:], outer, outer[1:], ((SKY, WHITE), (CYAN, WHITE), (WHITE, CYAN))):
                face([at_(s * a, za, -7), at_(s * b, zb, -7), at_(s * d, zd, -7), at_(s * c, zc, -7)], tone[0] if s < 0 else CYAN if tone[0] == SKY else tone[0])
                face([at_(s * a, za, -7), at_(s * b, zb, -7), at_(s * b, zb, 7), at_(s * a, za, 7)], BLUE if s > 0 else SKY)
        face([at_(-(half - 30), 74, -7), at_(half - 30, 74, -7), at_(half - 30, 90, -7), at_(-(half - 30), 90, -7)], WHITE)
        face([at_(-(half - 30), 74, -7), at_(half - 30, 74, -7), at_(half - 30, 74, 7), at_(-(half - 30), 74, 7)], SKY)
        taken.append((x, y, half + 40))
    # crystals and bergs, far enough from the road
    tries = 0
    while tries < 9000 and len(taken) < 150:
        tries += 1
        x, y = rnd.uniform(-60, 1084), rnd.uniform(-60, 1084)
        road, sea, _ = field(x / 16, y / 16)
        big = rnd.random()
        r = 9 + 26 * big ** 2
        h = r * rnd.uniform(1.7, 2.7) + 8
        if turn_table:
            r, h = r * .75, h * .45
        if road < r + (6 + h * 1.1 if turn_table else 13 + h * .12) or -3 < sea < 5 or any(math.dist((x, y), q[:2]) < q[2] + r + 6 for q in taken):
            continue
        taken.append((x, y, r))
        ice(x, y, r, h * (.8 if sea > 0 else 1), rnd.choice((4, 5, 5, 6)))
        if big > .5:
            w = rnd.uniform(0, 6)
            ice(x + r * .8 * math.cos(w), y + r * .8 * math.sin(w), r * .5, h * .5, 4)
    # the boards, flags, snowmen and buoys of the 3D race
    for kind, places in gen.scenery_of(t).items():
        if kind == "crystals":
            continue
        for x, y in places:
            if all(math.dist((x * 16, y * 16), q[:2]) > q[2] + 5 for q in taken):
                boards.append(({"right": "arrows", "left": "arrows"}.get(kind, kind), kind == "left", x * 16, y * 16, 1.15 if kind in ("right", "left") else 1.0))
    if turn_table:
        return tris, boards
    low, low_boards = scene(t, True)
    names = sorted({b[0] for b in boards + low_boards})
    pads = [(p, "P") for p in on_way(t, "pads")] + [(p, "R") for p in on_way(t, "ramps")]
    out = ["path %d %r" % (len(curve), whole)] + ["%r %r" % p for p in curve]
    waves = random.Random(5)
    out += ["views %d %r" % (n, first)] + ["%r %r %r" % (x, y, w) for (x, y), w in zip(way, looks)]
    out += ["waves %d" % 4] + ["%r %r %r" % (waves.uniform(.15, .5), waves.uniform(.15, .5), waves.uniform(0, 6)) for _ in range(4)]
    out += ["ground %r %r" % (t["half"], t["border"]), "lakes %d" % len(t["lakes"])] + ["%r %r %r %r" % q for q in t["lakes"]]
    out += ["fill %d" % len(t["fill"])] + ["%r %r %r %r" % q for q in t["fill"]]
    out += ["pads %d" % len(pads)] + ["%d %d %s" % (*p, k) for p, k in pads]
    for some in tris, low:
        out += ["tris %d" % len(some)] + ["%d " % c + " ".join("%.2f %.2f %.2f" % p for p in q) for c, *q in some]
    out += ["pictures %d" % len(names)]
    for name in names:
        rows = scenery.PICTURES[name]
        out += ["%d %d" % (len(rows[0]), len(rows))] + [" ".join("16" if c == "." else str(OF_LETTER[c]) for c in r) for r in rows]
    for some in boards, low_boards:
        out += ["boards %d" % len(some)] + ["%d %d %r %r %r" % (names.index(k), m, x, y, s) for k, m, x, y, s in some]
    faces = []
    for i, (f, _) in enumerate(craft.polygons((0, 1, 2, 3))):
        lit = dot(normal_of(f), (-.45, .75, -.5))
        tone = 0 if lit < .05 else 1 if lit < .62 else 2
        # 0 black, 1 white, 2 the colour of the craft, 3 its second one (only ours has it)
        c = (0, 0, 0) if i < 6 else (3, 3, 2) if i < 12 else (2, 2, 2) if i == 12 else (0, 1, 1) if i in (13, 14) else (1, 1, 1) if i < 18 else (3, 3, 1) if i < 26 else \
            (2, 2, 2) if (i - 26) % 6 == 5 else (0, 0, 0) if (i - 26) % 6 == 4 else (0, 3, 3)
        faces.append((c[tone], [(x * CRAFT_W / 154, z * CRAFT_W / 154, y * .9 * CRAFT_W / 154) for x, y, z in f]))
    out += ["craft %d" % len(faces)] + ["%d %d " % (c, len(f)) + " ".join("%.4f %.4f %.4f" % p for p in f) for c, f in faces]
    return out, way, looks, whole


def main():
    os.makedirs(OUT, exist_ok=True)
    t = tracks.TRACKS[int(sys.argv[1]) - 1 if len(sys.argv) > 1 else 0]
    out, way, looks, whole = scene(t, False)
    with open(os.path.join(OUT, "scene.txt"), "w") as f:
        f.write("\n".join(out) + "\n")
    subprocess.run(["rustc", "-O", "-o", os.path.join(OUT, "render"), os.path.join(ROOT, "rails", "render.rs")], check=True)
    subprocess.run([os.path.join(OUT, "render"), OUT], check=True)
    n = len(way)
    with open(os.path.join(OUT, "views.raw"), "rb") as f:
        views = f.read()
    with open(os.path.join(OUT, "seen.raw"), "rb") as f:
        seen = f.read()
    with open(os.path.join(OUT, "craft.raw"), "rb") as f:
        crafts = f.read()
    assert len(views) == n * W * H
    view = lambda i: [views[(i * H + y) * W:(i * H + y + 1) * W] for y in range(H)]
    ACROSS, DOWN = 8, 8
    sheets = 0
    for a in range(0, n, ACROSS * DOWN):
        rows = []
        for d in range(DOWN):
            group = [view(a + d * ACROSS + k) if a + d * ACROSS + k < n else [bytes(W)] * H for k in range(ACROSS)]
            rows += [b"".join(g[y] for g in group) for y in range(H)]
        png(os.path.join(OUT, "views_%d.png" % sheets), rows)
        sheets += 1
    def places(name):                                   # for each angle: its points, and where the middle of the world is on it (points of 320, lines)
        with open(os.path.join(OUT, name)) as f:
            return [list(map(int, l.split())) for l in f]
    maps, simple = places("maps.txt"), places("plain.txt")
    map_w, map_h = max(m[0] for m in maps + simple), max(m[1] for m in maps + simple)
    # the map that turns: as a bitmap; as text with a set of characters for 16 rows; the plain island with one set for all angles
    for name, some in ("maps", maps), ("tiled", maps), ("plain", simple):
        pictures, at = [], 0
        with open(os.path.join(OUT, name + ".raw"), "rb") as f:
            flat = f.read()
        for w, h, _, _ in some:
            pictures.append([flat[at + k * w:at + (k + 1) * w] for k in range(h)])
            at += w * h
        for k in range(8):                              # angle k, k + 8, k + 16 ... in one file, so each file is a rough turn
            png(os.path.join(OUT, "%s_%d.png" % (name, k)), [r + bytes(map_w - len(r)) for i in range(k, len(some), 8) for r in pictures[i] + [bytes(map_w)] * (map_h - len(pictures[i]))])
    with open(os.path.join(OUT, "ground.raw"), "rb") as f:
        ground = f.read()
    png(os.path.join(OUT, "ground.png"), [ground[i * 256:(i + 1) * 256] for i in range(256)])
    CW, CH = 32, 32
    for which, name in enumerate(("craft", "craft_flat")):
        png(os.path.join(OUT, name + ".png"), [b"".join(crafts[((which * SIZES * DIRS + s * DIRS + d) * CH + y) * CW:((which * SIZES * DIRS + s * DIRS + d) * CH + y + 1) * CW] for d in range(DIRS))
                                                      for s in range(1 if which else SIZES) for y in range(CH)])
    with open(os.path.join(OUT, "track.json"), "w") as f:
        json.dump(dict(name=t["name"], n=n, whole=round(whole, 2), step=whole / n, sheets=sheets, across=ACROSS, down=DOWN, w=W, h=H, horizon=HORIZON, eye=EYE, fx=FX, fy=FY, near=NEAR, far=FAR,
                       sizes=SIZES, dirs=DIRS, cw=CW, ch=CH, half=t["half"] * 16, pads=[[*p, 1] for p in on_way(t, "pads")] + [[*p, 2] for p in on_way(t, "ramps")], maps=maps, plain=simple, map_h=map_h, palette=["#" + p.hex() for p in PALETTE], x=[round(p[0], 2) for p in way], y=[round(p[1], 2) for p in way],
                       look=[round(a, 4) for a in looks], seen=[int.from_bytes(seen[i * 2:i * 2 + 2], "little") for i in range(n)]), f, separators=(",", ":"))
    for a, b in ("page.html", "index.html"), ("demo.js", "demo.js"):
        shutil.copy(os.path.join(ROOT, "rails", a), os.path.join(OUT, b))
    for i in range(0, n, max(1, n // 12)):
        double = [bytes(c for c in r[24:184] for _ in range(2)) for r in view(i)]
        png(os.path.join(OUT, "look_%03d.png" % i), [r for r in double])
    size = lambda name, count: sum(os.path.getsize(os.path.join(OUT, name % i)) for i in range(count))
    cells = sum(w // 4 * (h // 8) for w, h, _, _ in maps)
    with open(os.path.join(OUT, "tiled.bin"), "rb") as f:
        text = f.read()
    print(n, "views,", sheets, "sheets,", size("views_%d.png", sheets), "bytes;", len(maps), "maps", maps[0], maps[len(maps) // 8], size("maps_%d.png", 8), "and", size("tiled_%d.png", 8), "and", size("plain_%d.png", 8),
          "bytes. On the C64: views", n * W // 4 * H // 8 * 10, "maps as bitmaps", cells * 10, "as text", len(text), "packed about", len(zlib.compress(text, 9)), "; plain", sum(w // 4 * (h // 8) for w, h, _, _ in simple) + 2048)


if __name__ == "__main__":
    main()
