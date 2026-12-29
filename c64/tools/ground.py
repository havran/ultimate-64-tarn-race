"""The ground seen from above: tracks.py -> 128 x 128 characters in multicolour, at most 256 different ones. One texel of tarn-race is one point of the screen.
python3 tools/ground.py [1]: build/look_ground_1.png

Four colours for a whole track: 0 the road ($d021), 1 the water ($d022), 2 the ice ($d023), 3 the kerb (colour RAM, red). Few characters have another number 3: pads, ramps, boxes ("spots")."""
import collections
import hashlib
import math
import os
import pickle
import random
import struct
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tracks

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUILD = os.path.join(ROOT, "build")
C64 = [(0, 0, 0), (255, 255, 255), (129, 51, 56), (117, 206, 200), (142, 60, 151), (86, 172, 77), (46, 44, 155), (237, 241, 113),
       (142, 80, 41), (85, 56, 0), (196, 108, 113), (74, 74, 74), (123, 123, 123), (169, 255, 159), (112, 109, 235), (178, 178, 178)]      # Colodore
ROAD, WATER, ICE, KERB = range(4)
KERB_WIDE = 5
LONES = 256


def save(name, rows, zoom=1):
    data = b"".join((b"\0" + b"".join(bytes(c) * zoom for c in row)) * zoom for row in rows)
    chunk = lambda k, b: struct.pack(">I", len(b)) + k + b + struct.pack(">I", zlib.crc32(k + b))
    with open(os.path.join(BUILD, name), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", len(rows[0]) * zoom, len(rows) * zoom, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(data, 9)) + chunk(b"IEND", b""))


def kept(name, key, make):
    """make(), kept in build/ until the key changes"""
    path = os.path.join(BUILD, "%s_%s.pickle" % (name, hashlib.md5(repr(key).encode()).hexdigest()[:12]))
    if not os.path.exists(path):
        done = make()
        with open(path, "wb") as f:
            pickle.dump(done, f)
    with open(path, "rb") as f:
        return pickle.load(f)


# ---- from tarn-race/tools/gen.py: the same shapes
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


# ---- characters: 8 rows of 4 points; as a number of 64 bits, the first row on top
def char(rows):
    n = 0
    for r in rows:
        for c in r:
            n = n << 2 | c
    return n


def rows_of(n):
    return [[n >> 62 - 2 * (4 * y + x) & 3 for x in range(4)] for y in range(8)]


def bytes_of(n):
    return n.to_bytes(8, "big")


ODD = 0x5555555555555555
apart = lambda a, b: (((a ^ b) | (a ^ b) >> 1) & ODD).bit_count()
DIGIT = {".": ROAD, "w": WATER, "i": ICE, "k": KERB}
draw = lambda text: [char([[DIGIT[c] for c in row[x:x + 4]] for row in text.split()[y:y + 8]]) for y in range(0, len(text.split()), 8) for x in range(0, len(text.split()[0]), 4)]

ROADS = [char([[WATER * (u + 4 * v == k) for u in range(4)] for v in range(8)]) for k in (5, 26, 15, 12)] + [0] * 8
ICES = draw("""iiiiiiiiiiii iiiiiiiiiiii iiwiiiiiiiii iwwwiiiiiiii iiwiiiiiiiii iiiiiiiiiiwi iiiiiiiiiiii iiiiiiiiiiii""")
WATERS = draw("""wwwwwwwwwwww wwwwwwwwwwww wwiiwwwwwwww wiwwiwwwwwww wwwwwiwwwwww wwwwwwwwwwww wwwwwwwwwwww wwwwwwwwwwww""")
PAD_N = draw("""...kk... ..kkkk.. .kk..kk. kk....kk ...kk... ..kkkk.. .kk..kk. kk....kk""") * 2        # 2 x 2 characters: arrows to the north
RAMP = draw("""iiiiiiii iiiiiiii kkkkkkkk kkkkkkkk iiiiiiii iiiiiiii kkkkkkkk kkkkkkkk""") * 2
LINE = draw("""ii..ii.. ii..ii.. ii..ii.. ii..ii.. ..ii..ii ..ii..ii ..ii..ii ..ii..ii""")[:1]
BOX = draw("""kkkkkkkk k......k k.iiii.k k.ii.iik k....iik k...ii.k k..ii..k k..ii..k k......k k..ii..k k..ii..k k......k k......k k......k kkkkkkkk kkkkkkkk""")


def turned(four, times):
    """2 x 2 characters, a quarter to the right each time. Points are twice as wide as high: turned as 16 x 16 points"""
    p = [[0] * 16 for _ in range(16)]
    for q, n in enumerate(four):
        for y, r in enumerate(rows_of(n)):
            for x, c in enumerate(r):
                p[q // 2 * 8 + y][q % 2 * 8 + 2 * x] = p[q // 2 * 8 + y][q % 2 * 8 + 2 * x + 1] = c
    for _ in range(times):
        p = [[p[15 - x][y] for x in range(16)] for y in range(16)]
    return [char([[p[b + y][a + 2 * x] for x in range(4)] for y in range(8)]) for b in (0, 8) for a in (0, 8)]


def cluster(counts, k):
    """{character: how often} -> at most k characters, {old: new}"""
    items = sorted(counts, key=lambda n: (-counts[n], n))
    if len(items) <= k:
        return items, {n: n for n in items}
    near = {n: 99 for n in items}                       # the start: always the one that costs most now
    centres = []
    pick = items[0]
    for _ in range(k):
        centres.append(pick)
        for n in items:
            near[n] = min(near[n], apart(n, pick))
        pick = max(items, key=lambda n: near[n] ** 2 * counts[n])
    for step in range(12):
        groups = collections.defaultdict(list)
        for n in items:
            groups[min(range(len(centres)), key=lambda i: apart(n, centres[i]))].append(n)
        new = []
        for i in range(len(centres)):
            if not groups[i]:
                continue
            votes = [[0] * 4 for _ in range(32)]
            for n in groups[i]:
                for p in range(32):
                    votes[p][n >> 62 - 2 * p & 3] += counts[n]
            c = 0
            for v in votes:
                c = c << 2 | v.index(max(v))
            new.append(c)
        new = list(dict.fromkeys(new))
        while len(new) < k:                             # places that are free again: for the worst ones
            worst = max(items, key=lambda n: min(apart(n, c) for c in new) ** 2 * counts[n])
            if worst in new:
                break
            new.append(worst)
        if new == centres:
            break
        centres = new
    return centres, {n: min(centres, key=lambda c: apart(n, c)) for n in items}


def make(t, scenery=()):
    """-> chars: numbers of 64 bits; map: 128 rows of 128; spots: {(x, y): colour}; points, boxes, line"""
    way = tracks.curve(t)
    ends = length(way)
    field = fields(t)
    G = 4                                               # the fields each 4 texels, between them straight
    grid = [[field(x * G / 16, y * G / 16) for x in range(1024 // G + 1)] for y in range(1024 // G + 1)]

    def at(x, y):
        i, j = int(x // G), int(y // G)
        u, v = x / G - i, y / G - j
        a, b, c, d = grid[j][i], grid[j][i + 1], grid[j + 1][i], grid[j + 1][i + 1]
        return [(a[k] * (1 - u) + b[k] * u) * (1 - v) + (c[k] * (1 - u) + d[k] * u) * v for k in (0, 1)] + [a[2]]

    def colour(x, y, red):
        d, w, _ = at(x, y)
        if abs(d) < KERB_WIDE / 2:
            return KERB if red else ICE
        return ROAD if d < 0 else WATER if w > 0 else ICE

    rnd = random.Random(3)
    rows = [[None] * 128 for _ in range(128)]
    edges = collections.Counter()
    for y in range(128):
        for x in range(128):
            red = int(at(x * 8 + 4, y * 8 + 4)[2] / 16) % 2 == 0           # a kerb changes its colour between two characters
            rows[y][x] = char([[colour(x * 8 + 2 * u + 1, y * 8 + v + .5, red) for u in range(4)] for v in range(8)])
    plain = {char([[c] * 4] * 8): c for c in range(3)}
    fixed = {}
    for y in range(128):
        for x in range(128):
            c = plain.get(rows[y][x])
            if c is None:
                edges[rows[y][x]] += 1
            elif c == ROAD:
                rows[y][x] = ROADS[rnd.randrange(12)] if rnd.randrange(3) == 0 else 0
            else:
                p, n = (ICES, 9) if c == ICE else (WATERS, 5)
                k = rnd.randrange(n)
                rows[y][x] = p[k] if k < 2 and c == ICE else rows[y][x]
    for y in range(128):                                # waves are two characters wide
        for x in range(127):
            if rows[y][x] == rows[y][x + 1] == char([[WATER] * 4] * 8) and rnd.randrange(7) == 0:
                rows[y][x], rows[y][x + 1] = WATERS[:2]
    spots = {}

    def put(x, y, four, tint):
        for q, n in enumerate(four):
            rows[y + q // 2][x + q % 2] = n
            if tint is not None:
                spots[x + q % 2, y + q // 2] = tint
    direction = lambda x, y: min((math.dist((x, y), p), i) for i, p in enumerate(way))[1]
    for name, four, tint in ("pads", PAD_N, 7), ("ramps", RAMP, 4):
        for x, y in on_way(way, ends, t[name]):
            i = direction(x + .5, y + .5)
            (ax, ay), (bx, by) = way[i], way[(i + 1) % len(way)]
            times = round(math.atan2(bx - ax, ay - by) / math.pi * 2) % 4
            put(2 * x, 2 * y, turned(four, times), tint)
    lx, ly = t["line"]
    for x in range(int(2 * (lx - 5)), int(2 * (lx + 6))):
        for y in 2 * ly, 2 * ly + 1:
            if all(c in ROADS for c in [rows[y][x]]):
                rows[y][x] = LINE[0]
    n = t["points"]
    points = [way[next(i for i, e in enumerate(ends) if e >= (k + .5) * ends[-1] / n) % len(way)] for k in range(n)]
    bad = [(x + .5, y + .5) for x, y in on_way(way, ends, t["pads"]) + on_way(way, ends, t["ramps"])] + [way[0]]
    boxes = []
    for part in t["boxes"]:
        while min(math.dist(place(way, ends, part)[:2], q) for q in bad) < 5:
            part += .002
        boxes += [place(way, ends, part, side)[:2] for side in (-.59 * t["half"], 0, .59 * t["half"])]
    boxes = [(round(2 * x) - 1, round(2 * y) - 1) for x, y in boxes]      # characters
    fixed = list(dict.fromkeys(c for r in rows for c in r if c not in edges))
    fixed += [c for c in BOX if c not in fixed]
    centres, to = cluster(edges, LONES - len(fixed))
    chars = fixed + [c for c in centres if c not in fixed]
    number = {c: i for i, c in enumerate(chars)}
    wrong = sum(apart(c, to[c]) * k for c, k in edges.items())
    print("%s: %d characters, %d fixed, %d edges in %d places, %.2f points wrong in each" % (t["name"], len(chars), len(fixed), len(edges), sum(edges.values()), wrong / sum(edges.values())))
    return dict(chars=chars, rows=[[number[to.get(c, c)] for c in r] for r in rows], spots=spots, points=points, boxes=boxes, box=[number[c] for c in BOX], length=16 * ends[-1])


def track(i):
    with open(os.path.abspath(__file__), "rb") as f:
        key = f.read(), sorted(tracks.TRACKS[i].items(), key=str)
    return kept("ground", key, lambda: make(tracks.TRACKS[i]))


LOOKS = [(11, 14, 1, 2), (0, 6, 14, 2), (11, 8, 7, 2), (11, 4, 10, 2)]         # of each track: road, water, ice, kerb


def picture(i, looks=None):
    k, tints = track(i), looks or LOOKS[i]
    chars = [rows_of(c) for c in k["chars"]]
    box = {(x + q % 2, y + q // 2): n for x, y in k["boxes"] for q, n in enumerate(k["box"])}
    out = []
    for y in range(1024):
        row = []
        for x in range(1024):
            cell = x // 8, y // 8
            c = chars[box.get(cell, k["rows"][y // 8][x // 8])][y % 8][x % 8 // 2]
            row.append(C64[tints[c] if c < 3 else k["spots"].get(cell, 7 if cell in box else tints[3])])
        out.append(row)
    save("look_ground_%d.png" % (i + 1), out)
    return out


if __name__ == "__main__":
    os.makedirs(BUILD, exist_ok=True)
    for i in range(len(tracks.TRACKS)):
        if len(sys.argv) < 2 or str(i + 1) in sys.argv[1:]:
            picture(i)
