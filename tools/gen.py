"""python3 tools/gen.py: makes build/*.bin and build/gen.inc: palette, tiles and map of the track, panorama, pictures of the hovercraft, tables.
python3 tools/gen.py --look also saves pictures of them (build/look_*.png)."""
import math
import hashlib
import os
import pickle
import random
import struct
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import craft
import font
import scenery
import title
import tracks
from tree import normal_of, dot

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUILD = os.path.join(ROOT, "build")
PALETTE = [(12, 8, 30), (255, 255, 255), (238, 36, 58), (44, 214, 232), (128, 66, 214), (0, 158, 214), (24, 84, 226), (255, 222, 36),
           (255, 128, 12), (38, 22, 66), (255, 92, 176), (92, 82, 128), (112, 102, 152), (214, 244, 255), (166, 218, 255), (112, 200, 255)]
TRANSPARENT, WHITE, RED, AQUA, VIOLET, TEAL, BLUE, YELLOW, ORANGE, INK, PINK, ROAD, ROAD2, ICE, ICE2, SKY = range(16)
LINES, HORIZON = 112, 8         # lines of the ground; the first one is so far below the horizon
EYE, FOCUS = 24, 192            # height of the eye in texels; 192 points = 45 degrees. floor.asm counts with 192
EYE_2, HORIZON_2, DOUBLE_2 = 16, 4, 32       # the same with two players: a lower camera, half of the lines for each
DOUBLE = 48                     # from this line on two lines are the same


def save(name, rows, zoom=1):
    save_rgb(name, [[PALETTE[c] for c in row] for row in rows], zoom)


def save_rgb(name, rows, zoom=1):
    data = b"".join((b"\0" + b"".join(bytes(c) * zoom for c in row)) * zoom for row in rows)
    chunk = lambda k, b: struct.pack(">I", len(b)) + k + b + struct.pack(">I", zlib.crc32(k + b))
    with open(os.path.join(BUILD, name), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", len(rows[0]) * zoom, len(rows) * zoom, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(data, 9)) + chunk(b"IEND", b""))


# ---- edges. A tile with an edge holds no colours, but how far each texel is along one of DIRS directions, STEP a texel. The type of a tile (the byte in
# the map) says which of these tiles it is and what must be added; the sum is a place in "ramp", which has the colours: road, kerb, ice, shore, water,
# and the same backwards. So an edge can have any place and nearly any direction, and curves are curves.
DIRS, STEP, KERB = 12, 1.3, 4
PLAIN = ("pad", "ramp", "line", "water", "ice", "ice2", "road")


def ramp():
    """-> 256 colours, for each transition: its middle (backwards ones have a !), where the colours before it begin and where those behind it end"""
    flat, out, at, last = 28, [], {}, None
    one = lambda c: c * 17
    kerb = lambda c: [c] * 5
    shore = [ICE2, ICE2, AQUA, AQUA]
    for colour, name, colours in ((ROAD, "red", kerb(RED)), (ICE, "shore", shore), (TEAL, "shore!", shore[::-1]), (ICE, "red!", kerb(RED)), (ROAD, "white", kerb(WHITE)),
                                  (ICE, "white!", kerb(WHITE)), (ROAD, "", [])):
        start = len(out)
        out.extend([one(colour)] * flat)
        if last:
            at[last] += len(out),
        if name:
            at[name] = len(out) + len(colours) / 2, start
            out.extend(one(c) for c in colours)
        last = name
    assert len(out) == TEXTURES_AT, len(out)
    return out, at


def direction_tiles():
    tiles, lows = [], []
    for i in range(DIRS):
        w = math.pi * i / DIRS
        d = [[u * math.cos(w) + v * math.sin(w) for u in range(16)] for v in range(16)]
        lows.append(min(map(min, d)))
        tiles.append([round((x - lows[-1]) * STEP) for r in d for x in r])
        assert max(tiles[-1]) <= 28
    return tiles, lows


def fields(t):
    """For a point (in tiles): how far it is outside of the road, outside of the ice, and how far along the way (all in texels)"""
    way, rnd, HALF = tracks.curve(t), random.Random(5), t["half"]
    along = [0]
    for a, b in zip(way, way[1:]):
        along.append(along[-1] + math.dist(a, b) * 16)
    waves = [(rnd.uniform(.15, .5), rnd.uniform(.15, .5), rnd.uniform(0, 6)) for _ in range(4)]

    def at(x, y):
        best, where = 1e9, 0
        for i in range(0, len(way), 8):
            d = (way[i][0] - x) ** 2 + (way[i][1] - y) ** 2
            if d < best:
                best, where = d, i
        best = 1e9
        for i in range(where - 12, where + 12):         # and exactly, to the pieces between the points
            (ax, ay), (bx, by) = way[i % len(way)], way[(i + 1) % len(way)]
            dx, dy = bx - ax, by - ay
            q = max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)))
            d = math.hypot(ax + dx * q - x, ay + dy * q - y)
            if d < best:
                best, s = d, along[i % len(way)]
        within = False                                  # of the track: there the water is only in lakes
        for i in range(0, len(way), 8):
            (ax, ay), (bx, by) = way[i], way[(i + 8) % len(way)]
            if (ay > y) != (by > y) and x < ax + (y - ay) / (by - ay) * (bx - ax):
                within = not within
        water = -9
        if not within:
            shore = max(HALF + 1.7, 5.5 + .4 * sum(math.sin(x * a + y * b + c) for a, b, c in waves))
            water = max(best - shore, t["border"] - min(x, y, 64 - x, 64 - y)) - sum(h * max(0, 1 - math.hypot(x - a, y - b) / r) for a, b, r, h in t["fill"])
        elif t["inner"]:
            water = best - t["inner"] - .4 * sum(math.sin(x * a + y * b + c) for a, b, c in waves)
            water = min(water, best - HALF - 1.65)
        for cx, cy, rx, ry in t["lakes"]:
            dx, dy = x - cx or .001, y - cy
            q = math.hypot(dx / rx, dy / ry)
            water = max(water, min(best - HALF - 1.65, (1 - q) * q / math.hypot(dx / rx ** 2, dy / ry ** 2)))
        return (best - HALF) * 16, water * 16, s
    return at


# The plain tiles: 7 kinds from 3 tiles. A tile holds two patterns at once, what is added says which one is seen and in which colours
TEXTURES_AT = 224
NOISE = lambda u, v: (u * 7 + v * 13 + (u * v) % 5) % 16 in (3, 11)
DOTS = lambda u, v: (u - 5) ** 2 + (v - 9) ** 2 < 10 or (u - 12) ** 2 + (v - 4) ** 2 < 5
WAVES = lambda u, v: v % 8 == int(2 + 1.6 * math.sin(u * math.pi / 8 + v // 8 * 2)) and (u + v // 8 * 7) % 16 < 9
CHECKS = lambda u, v: (u // 4 + v // 4) % 2
CHEVRONS = lambda u, v: (v + abs(2 * u - 15) // 2) % 8 < 4
STRIPES = lambda u, v: 0 if v % 8 < 2 else 1 if v % 8 < 5 else 2
TEXTURES = [(NOISE, 2, DOTS, 2), (WAVES, 2, CHECKS, 2), (CHEVRONS, 2, STRIPES, 3)]
# kind: tile, which of its patterns, the two points of a texel for each value
KINDS = dict(pad=(2, 0, [(ORANGE, ORANGE), (YELLOW, YELLOW)]), ramp=(2, 1, [(WHITE, WHITE), (PINK, PINK), (VIOLET, VIOLET)]), line=(1, 1, [(INK, INK), (WHITE, WHITE)]),
             water=(1, 0, [(TEAL, TEAL), (AQUA, AQUA)]), ice=(0, 0, [(ICE, ICE), (ICE2, ICE)]), ice2=(0, 1, [(ICE, ICE), (ICE2, ICE2)]), road=(0, 0, [(ROAD, ROAD), (ROAD2, ROAD)]))


def tiles_and_ramp():
    """-> the tiles (the plain ones, then the edges), the 256 colours, where the transitions are, lows, for each plain kind (tile, what must be added)"""
    colours, at = ramp()
    plain = []
    for name in PLAIN:
        tile, which, pairs = KINDS[name]
        _, n, _, m = TEXTURES[tile]
        plain.append((tile, len(colours)))
        colours += [a | b << 4 for k in range(n * m) for a, b in [pairs[k // n if which else k % n]]]
    assert len(colours) <= 256, len(colours)
    colours += [0] * (256 - len(colours))
    tiles = [[int(f(u, v)) + n * int(g(u, v)) for v in range(16) for u in range(16)] for f, n, g, _ in TEXTURES]
    turned, lows = direction_tiles()
    return tiles + turned, colours, at, lows, plain


TILES, COLOURS, AT, LOWS, PLAIN_TYPES = tiles_and_ramp()
TILE_PAGE = 0x27
TYPES = 224, 224, 240, 224      # in each region; what is left at the ends: main.asm, times_l


def length(way):
    ends = [0]
    for a, b in zip(way, way[1:] + way[:1]):
        ends.append(ends[-1] + math.dist(a, b))
    return ends


def place(way, ends, part, side=0):
    """A point of the way, part = 0 to 1, so many tiles to the right of the middle; and the direction there"""
    k = next(i for i, e in enumerate(ends) if e >= part % 1 * ends[-1]) % len(way)
    (ax, ay), (bx, by) = way[k], way[(k + 1) % len(way)]
    size = math.dist((ax, ay), (bx, by))
    dx, dy = (bx - ax) / size, (by - ay) / size
    return ax - dy * side, ay + dx * side, dx, dy


def on_way(way, ends, items):
    """pads and ramps: tiles, or places on the way: there two tiles side by side"""
    out = []
    for p in items:
        if isinstance(p, tuple) and isinstance(p[1], int):
            out.append(p)
            continue
        part, side = p if isinstance(p, tuple) else (p, 0)
        x, y, dx, dy = place(way, ends, part, side)
        if abs(dx) < abs(dy):
            out += [(round(x) - 1, int(y)), (round(x), int(y))]
        else:
            out += [(int(x), round(y) - 1), (int(x), round(y))]
    return out


def track(t):
    """All of one track, kept in build/track_*.pickle: that takes some seconds"""
    with open(os.path.abspath(__file__), "rb") as f:
        name = hashlib.md5(repr(sorted(t.items())).encode() + f.read()).hexdigest()[:12]
    path = os.path.join(BUILD, "track_%s.pickle" % name)
    if not os.path.exists(path):
        done = make_track(t)
        with open(path, "wb") as f:
            pickle.dump(done, f)
    with open(path, "rb") as f:
        return pickle.load(f)


def make_track(t):
    """-> rows: the types of the map; regions: for each 16 rows the types (tile, what must be added); points, boxes, length in texels, pads, ramps"""
    way = tracks.curve(t)
    ends = length(way)
    pads, ramps = on_way(way, ends, t["pads"]), on_way(way, ends, t["ramps"])
    field, dots = fields(t), 0
    want, rows = {}, [[None] * 64 for _ in range(64)]
    grid = [(u, v) for u in range(0, 16, 3) for v in range(0, 16, 3)]
    for y in range(64):
        for x in range(64):
            f = [field(x + (u + .5) / 16, y + (v + .5) / 16) for u, v in grid]
            if (x, y) in pads or (x, y) in ramps:
                rows[y][x] = PLAIN.index("pad" if (x, y) in pads else "ramp")
                continue
            edge = None
            for k, half in (0, KERB / 2), (1, 1.6):
                d = [p[k] for p in f]
                if min(d) < half and max(d) > -half:
                    assert edge is None, "%s: two edges in the tile %d, %d" % (t["name"], x, y)
                    edge = k, d
            if edge is None:
                n = "road" if f[0][0] < 0 else "water" if f[0][1] > 0 else "ice"
                if n == "ice":                          # some have dots: unpack.asm finds out the same
                    dots = (dots * 5 + 17) & 255
                    n = "ice2" if dots < 77 else "ice"
                rows[y][x] = PLAIN.index("line" if n == "road" and y == t["line"][1] and abs(x - t["line"][0]) < 5 else n)
                continue
            k, d = edge                                 # the plane that fits best: a * u + b * v + c
            mean = sum(d) / len(d)
            m = sum(u for u, _ in grid) / len(grid)
            q = sum((u - m) ** 2 for u, _ in grid)
            a, b = sum((u - m) * e for (u, _), e in zip(grid, d)) / q, sum((v - m) * e for (_, v), e in zip(grid, d)) / q
            size = math.hypot(a, b) or 1
            a, b, mean = a / size, b / size, mean / max(size, .3)
            w = round(math.atan2(b, a) / math.pi * DIRS) % (2 * DIRS)
            back = w >= DIRS
            i = w % DIRS
            name = "shore" if k else ("red", "white")[int(f[14][2] / 16) % 2]
            # what must be added so that the middle of the tile is right
            middle = m * math.cos(math.pi * i / DIRS) + m * math.sin(math.pi * i / DIRS) - LOWS[i]
            at = AT[name + "!" * back][0] + STEP * (-mean if back else mean) - middle * STEP
            want.setdefault((i, name + "!" * back), []).append((at, x, y))
    regions = []                                        # 16 rows of tiles each, with 256 types of their own; the plain ones are the same in all
    turned = TILES[len(TEXTURES):]
    for r in range(4):
        types = PLAIN_TYPES[:]
        for wide in range(0, 60):                       # near ones become the same type, until there are few enough
            groups = []
            for (i, name), places in sorted(want.items()):
                for at, x, y in sorted(p for p in places if p[2] // 16 == r):
                    if groups and groups[-1][0] == i and groups[-1][2] == name and at - groups[-1][1][0][0] <= .5 + wide * (.8 if "shore" in name else .15):
                        groups[-1][1].append((at, x, y))
                    else:
                        groups.append((i, [(at, x, y)], name))
            if len(groups) + len(types) <= TYPES[r]:
                break
        else:
            sys.exit("too many types")
        for i, places, name in groups:
            _, low, high = AT[name]                     # not into the next transition
            c = max(low, min(high - 1 - max(turned[i]), round((places[0][0] + places[-1][0]) / 2)))
            for _, x, y in places:
                rows[y][x] = len(types)
            types.append((len(TEXTURES) + i, c))
        now = {}                                        # new numbers: as they come in the map, so "pack" need not write them down
        for y in range(16 * r, 16 * r + 16):
            for x in range(64):
                if rows[y][x] >= len(PLAIN):
                    rows[y][x] = now.setdefault(rows[y][x], len(PLAIN) + len(now))
        types[len(PLAIN):] = [types[k] for k in now]
        print("%s, rows %d: %d edges, %d types, kerbs up to %.1f texels apart are one" % (t["name"], 16 * r, sum(len(g[1]) for g in groups), len(types), (.5 + wide * .15) / STEP))
        regions.append(types + [(0, 0)] * (256 - len(types)))
    n = t["points"]                                     # on the way, all as far from each other
    points = [way[next(i for i, e in enumerate(ends) if e >= (k + .5) * ends[-1] / n) % len(way)] for k in range(n)]
    bad = [(x + .5, y + .5) for x, y in pads + ramps] + [way[0]]
    boxes = []
    for part in t["boxes"]:
        while min(math.dist(place(way, ends, part)[:2], q) for q in bad) < 5:
            part += .002
        boxes += [place(way, ends, part, side)[:2] for side in (-.59 * t["half"], 0, .59 * t["half"])]
    return dict(rows=rows, regions=regions, points=points, boxes=boxes, length=16 * ends[-1], pads=pads, ramps=ramps, colours=t["colours"])


def scenery_of(t):
    """scenery.places of a track, kept in build/scenery_*.pickle"""
    with open(os.path.join(ROOT, "tools", "scenery.py"), "rb") as f:
        name = hashlib.md5(repr(sorted(t.items())).encode() + f.read()).hexdigest()[:12]
    path = os.path.join(BUILD, "scenery_%s.pickle" % name)
    if not os.path.exists(path):
        done = scenery.places(t, tracks.curve(t), fields(t))
        with open(path, "wb") as f:
            pickle.dump(done, f)
    with open(path, "rb") as f:
        return pickle.load(f)


def picture(number, k, kinds={}):
    """build/look_track_*.png, and how the ground looks in its colours"""
    old = PALETTE[:]
    for i, c in k["colours"].items():
        PALETTE[i] = c
    kind = lambda x, y: k["regions"][y // 256][k["rows"][y // 16][x // 16]]
    dot_at = lambda x, y: COLOURS[TILES[kind(x, y)[0]][y % 16 * 16 + x % 16] + kind(x, y)[1]] & 15
    p = [[dot_at(x, y) for x in range(1024)] for y in range(1024)]
    for q, (x, y) in enumerate(k["points"] + k["boxes"]):
        for a in range(-3, 4):
            for b in range(-3, 4):
                p[round(y * 16) + a][round(x * 16) + b] = PINK if q < len(k["points"]) else YELLOW
    for name, places in kinds.items():
        for x, y in places:
            for a in range(-6, 7):
                for b in range(-6, 7):
                    if abs(a) == 6 or abs(b) == 6 or abs(a) < 3 and abs(b) < 3:
                        p[int(y * 16) + a][int(x * 16) + b] = {"right": RED, "left": RED, "flag": INK}.get(name, (ORANGE, VIOLET, BLUE)[list(kinds)[3:].index(name) if name in list(kinds)[3:] else 0])
    save("look_track_%d.png" % (number + 1), p)
    PALETTE[:] = old


def pack(k):
    """The map and its types in few bytes; boot.asm unpacks it. For each 16 rows: runs, and then for each new type what must be added and its tile (4 bits).
    A run: bits 0 to 2 the plain tile, 7: new types, each one the next number; bits 3 to 7: how many, 1 less. $ff: the next byte is a type that was there."""
    out = []
    for r in range(4):
        runs, new = [], len(PLAIN)
        for c in sum(k["rows"][16 * r:16 * r + 16], []):
            if c >= len(PLAIN) and c < new:
                runs.append([None, c])
                continue
            kind = 7 if c == new else PLAIN.index("ice") if c == PLAIN.index("ice2") else c
            new += c == new
            if runs and runs[-1][0] == kind and runs[-1][1] < (31 if kind == 7 else 32):
                runs[-1][1] += 1
            else:
                runs.append([kind, 1])
        for kind, n in runs:
            out += [255, n] if kind is None else [kind | n - 1 << 3]
        types = k["regions"][r][len(PLAIN):new]
        nibbles = [t - len(TEXTURES) for t, _ in types] + [0]
        out += [c for _, c in types] + [nibbles[i] | nibbles[i + 1] << 4 for i in range(0, len(types), 2)]
    return out


def code(text):
    """In the letters of the game, main.asm: .cdef"""
    return ["0123456789 ABCDEFGHIJKLMNOPQRSTUVWXYZ".find(c) if c not in "#.:/=-!" else 48 + "#.:/=-!".index(c) for c in text]


INFO = dict(numbers=0, start_x=6, text=32, way=112, palette=208)
BEHIND = 23, 20, 5, 7, 10, 12, 15, 17          # the line, 4 texels: our place at the start, the last one, and those of the others


def info(i, t, k):
    """The page with all the rest about a track: load.asm and cold.asm read it"""
    out = [0] * 256
    def put(name, values):
        for a, v in enumerate(values):
            assert 0 <= v < 256, (t["name"], name, values)
            out[INFO[name] + a] = v
    n, (x, row) = t["points"], t["line"]
    assert n <= 48 and n % 2 == 0
    put("numbers", [n, row * 4 + 2, row * 4 + 2 - 20, (x + 8) * 4, t["ahead"]])
    road = lambda y: min((p for p in tracks.curve(t) if abs(p[0] - x) < 4), key=lambda p: abs(p[1] - y))[0]
    side = 6 if t["half"] > 3 else 5
    put("start_x", [round(road(row + .5 + b / 4) * 4) + s * side for b, s in zip(BEHIND, (1, -1) * 4)])
    rows = " %d/%d %-14s %.1f KM BEST -:--.--" % (i + 1, len(tracks.TRACKS), t["name"], k["length"] / 1000), " LEFT RIGHT - TRACK/CUP   UP - PLAYERS"
    assert max(map(len, rows)) <= 39                    # one.asm writes the record to column 32
    put("text", code(rows[0].ljust(40)) + code(rows[1].ljust(40)))
    put("way", [round(p[c] * 4) for c in (0, 1) for p in (k["points"] + [(0, 0)] * 48)[:48]])
    put("palette", [v for c in range(16) for v in k["colours"].get(c, PALETTE[c])])
    return out


# ---- the panorama: 160 characters around, 8 lines of them, two points to a colour
def panorama():
    W, H = 640, 64
    p = [[0] * W for _ in range(H)]
    rnd = random.Random(11)
    def mountain(x, top, steep, snow):                  # in characters; steep: lines for a point
        base = 56
        for y in range(top * 8, base):
            w = (y - top * 8) // steep + 1
            for i in range(-w, w):
                xx = (x * 4 + i) % W
                p[y][xx] = 1 if y < top * 8 + snow and (y < top * 8 + snow - 4 or (i & 3) < 2) else 2 if i >= 0 else 3
    for x in range(0, 160, 5):                          # far, low ones first
        mountain(x + rnd.randrange(3), 5, 2, 8)
    x = 0
    while x < 158:
        t = rnd.choice((3, 4, 4, 5))
        mountain(x, t, 2, 12 if t < 5 else 8)
        x += rnd.choice((5, 7, 9, 12))
    for cx, cy, r in ((90, 15, 13), (420, 11, 7)):      # two planets
        for y in range(H):
            for xx in range(-20, 20):
                if (xx * 2) ** 2 + (y - cy) ** 2 < r * r and p[y][cx + xx] == 0:
                    p[y][cx + xx] = 1 if (xx * 2 + r // 3) ** 2 + (y - cy + r // 3) ** 2 < r * r // 5 else 3 if xx * 2 + y - cy < r * .6 else 2
    for i in range(9):                                  # clouds, all from the same characters
        cx, cy = (i * 71 + 200) % W // 4 * 4, 8 * (i % 3) + 4
        for y in range(6):
            for xx in range((3 - abs(y - 3)) * -5 - 6, (3 - abs(y - 3)) * 5 + 6):
                q = (cx + xx) % W
                if p[cy + y][q] == 0:
                    p[cy + y][q] = 1
    chars, cells = {}, []
    for r in range(8):
        for c in range(160):
            b = bytes(sum(p[r * 8 + y][c * 4 + i] << (6 - 2 * i) for i in range(4)) for y in range(8))
            cells.append(chars.setdefault(b, len(chars)))
    assert len(chars) <= 192, "%d characters" % len(chars)
    return p, list(chars), cells


# ---- the hovercraft 5 angles, 64 x 32 points each
CRAFT_TOP = 2                   # lines above it are empty in all pictures
ANGLES = (0, 13, 28, 80, 150)      # to the right; draw.asm turns them round for the left. rivals.asm chooses


def craft_faces():
    out = []
    for i, (f, _) in enumerate(craft.polygons((0, 1, 2, 3))):
        n = normal_of(f)
        lit = dot(n, (-.45, .75, -.5))
        if i < 6: c = (INK, BLUE, SKY)                          # skirt
        elif i < 12: c = (RED, RED, ORANGE)                     # panels
        elif i == 12: c = (ORANGE, ORANGE, YELLOW)              # deck
        elif i == 13: c = (BLUE, AQUA, AQUA)                    # screen
        elif i == 14: c = (BLUE, AQUA, AQUA)                    # its back
        elif i < 18: c = (ROAD2, ICE2, WHITE)                   # cabin
        elif i < 26: c = (VIOLET, PINK, WHITE)                  # consoles
        elif (i - 26) % 6 == 5: c = (YELLOW,) * 3               # glow
        elif (i - 26) % 6 == 4: c = (INK,) * 3
        else: c = (VIOLET, ROAD2, ICE)
        out.append(([(x, y * .9, z * .62) for x, y, z in f], c[0 if lit < .05 else 1 if lit < .62 else 2]))
    return out


def craft_picture(angle):
    w, tilt = math.radians(angle), math.radians(21)
    W, H, S = 64, 32, 3
    depth, pic = {}, {}
    roll = math.radians(min(angle, 30) * .22)
    for f, colour in craft_faces():
        q = []
        for x, y, z in f:
            x, z = x * math.cos(w) + z * math.sin(w), z * math.cos(w) - x * math.sin(w)
            x, y = x * math.cos(roll) + y * math.sin(roll), y * math.cos(roll) - x * math.sin(roll)
            y, z = y * math.cos(tilt) + z * math.sin(tilt), z * math.cos(tilt) - y * math.sin(tilt)
            k = .228 * 800 / (800 + z)
            q.append((32 + x * k, 27 - y * k, z))
        for t in range(1, len(q) - 1):
            a, b, c = q[0], q[t], q[t + 1]
            area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            if abs(area) < 1e-6:
                continue
            for sy in range(max(0, int(min(p[1] for p in (a, b, c)) * S)), min(H * S, int(max(p[1] for p in (a, b, c)) * S) + 2)):
                for sx in range(max(0, int(min(p[0] for p in (a, b, c)) * S)), min(W * S, int(max(p[0] for p in (a, b, c)) * S) + 2)):
                    x, y = (sx + .5) / S, (sy + .5) / S
                    u = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
                    v = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
                    if u >= 0 and v >= 0 and u + v <= 1:
                        z = a[2] + u * (b[2] - a[2]) + v * (c[2] - a[2])
                        if z < depth.get((sx, sy), 1e9):
                            depth[sx, sy], pic[sx, sy] = z, colour
    rows = [[0] * W for _ in range(H)]
    for y in range(H):
        for x in range(W):
            c = [pic.get((x * S + i, y * S + j)) for i in range(S) for j in range(S)]
            got = [k for k in c if k is not None]
            if len(got) * 2 > len(c):
                rows[y][x] = max(sorted(set(got)), key=got.count)
    full = [r[:] for r in rows]
    for y in range(H):                                          # a dark line around it
        for x in range(W):
            if not full[y][x] and any(0 <= a < W and 0 <= b < H and full[b][a] for a, b in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))):
                rows[y][x] = INK
    return rows


def lines(name, values, form="$%02x"):
    return "%s\n" % name + "".join("    .byte " + ", ".join(form % v for v in values[i:i + 16]) + "\n" for i in range(0, len(values), 16))


def main():
    os.makedirs(BUILD, exist_ok=True)
    write = lambda name, data: open(os.path.join(BUILD, name), "wb").write(bytes(data))
    write("tiles.bin", sum(TILES, []))
    write("ramp.bin", COLOURS)
    packed = []
    scenes = [scenery.data(t, scenery_of(t), track(t)["boxes"], 0) for t in tracks.TRACKS]
    size = max(map(len, scenes))
    for i, t in enumerate(tracks.TRACKS):
        k = track(t)
        page = info(i, t, k)
        packed += pack(k) + page
        scenes[i] = scenery.data(t, scenery_of(t), k["boxes"], TILE_PAGE * 256 - size)
        scenes[i] += [0] * (size - len(scenes[i]))
        write("track_%d.bin" % (i + 1), sum(k["rows"], []) + [TILE_PAGE + a for r in k["regions"] for a, _ in r] + [c for r in k["regions"] for _, c in r] + page)
        print("track %d, %s: lap %d texels, %d bytes packed" % (i + 1, t["name"], k["length"], len(pack(k))))
        if "--look" in sys.argv:
            picture(i, k, scenery_of(t))
    write("tracks.bin", packed)
    write("scenes.bin", sum(scenes, []))
    write("cup.bin", title.cup())
    write("title.bin", title.sprites() + [v for c in range(16) for v in title.PALETTE.get(c, PALETTE[c])] + [c for t in tracks.TRACKS for c in t["land"]])
    p, chars, cells = panorama()
    letters = font.data()
    assert len(letters) <= 48 * 8
    signs = [[0xff] * 8, [0, 0, 0, 0, 0, 0x30, 0x30, 0], [0, 0x30, 0x30, 0, 0x30, 0x30, 0, 0], [2, 4, 8, 16, 32, 64, 128, 0],
             [0, 0x7e, 0x7e, 0x7e, 0x7e, 0x7e, 0x7e, 0], [0, 0, 0, 0x7c, 0, 0, 0, 0], [0x10, 0x10, 0x10, 0x10, 0x10, 0, 0x10, 0],
             [0, 0x10, 0x10, 0x7c, 0x10, 0x10, 0, 0]]
    font_all = (letters + [0] * 384)[:384] + sum(signs, [])                    # 48 ... : full, ".", ":", "/", bar, "-", "!", "+"
    write("chars.bin", (font_all + [0] * 576)[:576] + [b for c in chars for b in c])
    write("sky.bin", [72 + c for c in cells])
    pics = [craft_picture(a) for a in ANGLES]
    out = []                            # a column: lines CRAFT_TOP to 28 of two points; then from where to where (not included) each of the two has points
    for pic in pics:
        assert not any(map(any, pic[:CRAFT_TOP] + pic[CRAFT_TOP + 27:]))
        for x in range(0, 64, 2):
            out += [pic[y][x] | pic[y][x + 1] << 4 for y in range(CRAFT_TOP, CRAFT_TOP + 27)] + [0]
            for k in x, x + 1:
                full = [y for y in range(32) if pic[y][k]] or [31, 0]           # none: ends before it begins
                assert len(full) == full[-1] - full[0] + 1 or full == [31, 0], "a hole in the hovercraft"
                out += [full[0], full[-1] + 1]
    write("craft.bin", out)
    s = [min(65535, round(2 * EYE * 4096 / (y + HORIZON + (.5 if y >= DOUBLE else 0)))) for y in range(LINES)]
    s2 = [min(65535, round(2 * EYE_2 * 4096 / (y + HORIZON_2 + (1 if y >= DOUBLE_2 else .5)))) for y in range(LINES // 2)] + [0] * (LINES // 2)
    assert max(s + s2) < 8 * 4096
    write("scale_2.bin", [v & 255 for v in s2] + [v >> 8 for v in s2])
    with open(os.path.join(BUILD, "gen.inc"), "w") as f:
        f.write("CRAFT_TOP = %d\nLINES = %d\nDOUBLE = %d\nHORIZON_1 = %d\nEYE_1 = %d\nDOUBLE_2 = %d\nHORIZON_2 = %d\nEYE_2 = %d\nTRACKS = %d\nTILE_PAGE = %d\nPLAIN = %d\n" % (CRAFT_TOP, LINES, DOUBLE, HORIZON, EYE, DOUBLE_2, HORIZON_2, EYE_2, len(tracks.TRACKS), TILE_PAGE, len(PLAIN)))
        f.write("SCENE_SIZE = %d\nMOST = %d\nKINDS = %d\n" % (size, scenery.MOST, len(scenery.FIRST) + 3))
        f.write("TEXTURES = %d\nTILES_SIZE = %d\nSTART_BEHIND = [%s]\n" % (len(TEXTURES), 256 * len(TILES), ", ".join(map(str, BEHIND))))
        row = " CUP  ALL 4 TRACKS %.1f KM BEST --" % (sum(track(t)["length"] for t in tracks.TRACKS) / 1000)
        f.write("CUP_ROW = [%s]\n" % ", ".join(map(str, code(row.ljust(40)))))
        f.write("".join("I_%s = %d\n" % (a, v) for a, v in INFO.items()))
        f.write("PLAIN_TILES = [%s]\nPLAIN_ADDS = [%s]\n" % (", ".join(str(TILE_PAGE + t) for t, _ in PLAIN_TYPES), ", ".join(str(a) for _, a in PLAIN_TYPES)))
        f.write("".join("T_%s = %d\n" % (n.upper(), i) for i, n in enumerate(PLAIN)))
    with open(os.path.join(BUILD, "scale.inc"), "w") as f:
        f.write(lines("scale_l", [v & 255 for v in s]) + lines("scale_h", [v >> 8 for v in s]))
    print("%d tiles, %d characters in the panorama" % (len(TILES), len(chars)))
    if "--look" in sys.argv:
        save("look_sky.png", [[(BLUE if y < 24 else SKY, WHITE, ROAD2, (YELLOW if y < 24 else VIOLET))[c] for c in r for _ in (0, 1)] for y, r in enumerate(p)])
        save("look_craft.png", [sum((pic[y] for pic in pics), []) for y in range(32)], 4)


if __name__ == "__main__":
    main()
