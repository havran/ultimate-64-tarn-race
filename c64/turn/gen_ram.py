"""python3 turn/gen_ram.py [TRACK]: what the map that turns needs without a REU (turn/from_ram.asm), into build/turn. Also the model of it: picture().

The world is 128 x 128 entries of 8 texels, a page for each row: 128 bytes "what", 128 bytes "how far".
  what < 128: a character, the whole neighbourhood looks like this.  what >= 128: an edge: 1 kind(1) direction(6, 0 to 31): kind 0 road / kerb / snow, 1 snow / sea, and where it looks
  how far: from the middle of the entry to the edge, in texels, + MIDDLE (0 to 2 * MIDDLE). These numbers are characters of the sea too: a column beyond the world reads them.
A cell of the screen takes the entry nearest to it. The rest (up to half an entry for the column and for the row) is rounded to 7 x 7 classes; NEAR says how much nearer the edge is
for each class and direction. The sum chooses the page of the table with the characters, kind and direction (against the angle of the picture) the byte in it."""
import json
import math
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "build", "turn")
sys.path.insert(0, os.path.join(ROOT, "..", "tarn-race", "tools"))      # "gen" is the one there
import gen
import tracks

ANGLES, TILT, KERB = 64, .6, 6
SEVENTHS, MIDDLE, BIAS, FIRST, PAGES = 7, 13, 13, 8, 24
BAND = 8                                        # so far from an edge (texels, middle of the cell) it can still be seen, nearly always
COLUMN, ROW = 19, 11                            # the cell in whose middle an entry lies exactly
COLUMNS, ROWS = 39, 16
SEA, WAVES, ROAD, DOTS, SNOW, SPECKS, LINE, PAD, RAMP, EDGES = 0, 24, 27, 28, 29, 30, 31, 32, 33, 34
ART = {WAVES: ["....", "..WW", "....", "....", "....", "WW..", "....", "...."], WAVES + 1: ["....", "....", "WWW.", "....", "....", "....", "....", "...."], WAVES + 2: ["....", "....", "....", "....", ".WWW", "....", "....", "...."],
       DOTS: ["....", ".W..", ".W..", "....", "....", "....", "....", "...."], SPECKS: ["....", "...B", "....", "....", "....", "B...", "....", "...."],
       LINE: ["WW..", "WW..", "WW..", "WW..", "..WW", "..WW", "..WW", "..WW"], PAD: [".WW.", "WRRW", "R..R", "....", ".WW.", "WRRW", "R..R", "...."], RAMP: ["WWWW", "WWWW", "BBBB", "BBBB", "WWWW", "WWWW", "BBBB", "BBBB"]}
GROUND = {**{c: 6 for c in range(ROAD)}, ROAD: 0, DOTS: 0, SNOW: 1, SPECKS: 1, LINE: 0, PAD: 2, RAMP: 3}


def hash_(x, y):
    v = (x * 374761393 + y * 668265263) & 0xffffffff
    v = (v ^ v >> 13) * 1274126177 & 0xffffffff
    return ((v ^ v >> 16) & 0xffff) / 65536


def world(t):
    """The entries of a track: what[y][x], far[y][x]"""
    at = gen.fields(t)
    what, far = [[SEA] * 128 for _ in range(128)], [[0] * 128 for _ in range(128)]
    lines = min((at(t["line"][0], t["line"][1] + .5)[2] + k * 2 for k in (0,)), default=0)
    whole = max(at(x + .5, y + .5)[2] for y in range(64) for x in range(64))
    pads = {tuple(p): PAD for p in t["pads"] if isinstance(p, tuple)}
    pads.update({tuple(p): RAMP for p in t["ramps"] if isinstance(p, tuple)})
    for y in range(128):
        for x in range(128):
            u, v = x / 2 + .25, y / 2 + .25
            road, sea, s = at(u, v)
            s = (s - lines) % whole
            values = (road - KERB / 2, sea - 1)
            kind = 0 if abs(values[0]) <= BAND + KERB / 2 else 1 if abs(values[1]) <= BAND else None
            patch = hash_(x // 2, y // 2)
            if kind is not None:
                h = .1
                dx = at(u + h, v)[kind] - at(u - h, v)[kind]
                dy = at(u, v + h)[kind] - at(u, v - h)[kind]
                what[y][x] = 128 + 64 * kind + round(math.atan2(dy, dx) * 16 / math.pi) % 32
                far[y][x] = max(0, min(2 * MIDDLE, round(values[kind]) + MIDDLE))
            elif road < 0:
                what[y][x] = pads.get((x // 2, y // 2)) or (LINE if s < 17 else DOTS if patch < .3 else ROAD)
            elif sea < 1:
                what[y][x] = SPECKS if patch < .3 else SNOW
            else:
                what[y][x] = WAVES + int(patch * 40) if patch * 40 < 3 else SEA
    for row in what:                            # rows without land are one page, so no waves there
        if max(row) < ROAD:
            row[:] = [SEA] * 128
    return what, far


# ---- the tables
near = [[round(8 * (((k % SEVENTHS + .5) / SEVENTHS - .5) * math.cos(d * math.pi / 16) + ((k // SEVENTHS + .5) / SEVENTHS - .5) * math.sin(d * math.pi / 16))) + BIAS for d in range(32)] for k in range(SEVENTHS ** 2)]


def tile(kind, rel, d):
    """The 4 x 8 points (0 road, 1 snow, 2 sea, 3 kerb) of a cell whose middle is d texels behind the edge (kind 0: behind the middle of the kerb), which looks to rel / 32 of a turn against us"""
    w, out = rel * math.pi / 16, []
    for y in range(8):
        for x in range(4):
            v = d + (x * 2 - 3) * math.sin(w) - (y - 3.5) / TILT * math.cos(w)
            out.append((0 if v < -KERB / 2 else 3 if v < KERB / 2 else 1) if kind == 0 else (1 if v < 0 else 2))
    return tuple(out)


def characters():
    """-> the set, and the table [page][kind][rel] of numbers"""
    chars = [(2,) * 32 for _ in range(EDGES)]
    for c, ground in (ROAD, 0), (DOTS, 0), (SNOW, 1), (SPECKS, 1), (LINE, 0), (PAD, 0), (RAMP, 0):
        chars[c] = (ground,) * 32
    for c, rows in ART.items():
        chars[c] = tuple({"W": 1, "B": 2, "R": 3, ".": chars[c][0]}[p] for r in rows for p in r)
    plain = {(0,) * 32: ROAD, (1,) * 32: SNOW, (2,) * 32: SEA}
    table = [[[tile(kind, rel, 2 * (p + FIRST) + .5 - MIDDLE - 2 * BIAS) for rel in range(32)] for kind in (0, 1)] for p in range(PAGES)]
    used = {}
    for page in table:
        for rels in page:
            for c in rels:
                if c not in plain:
                    used[c] = used.get(c, 0) + 1
    into, room, wrong = {}, 256 - EDGES, 0
    differ = lambda a, b: sum(p != q for p, q in zip(a, b))
    names = list(used)
    far = {(a, b): differ(names[a], names[b]) for a in range(len(names)) for b in range(a)}
    count = {k: used[n] for k, n in enumerate(names)}
    while len(count) > room:                    # the two that cost least become one
        a, b = min(far, key=lambda p: far[p] * min(count[p[0]], count[p[1]]))
        if count[a] > count[b]:
            a, b = b, a
        wrong += far[max(a, b), min(a, b)] * count[a]
        into[a] = b
        count[b] += count.pop(a)
        far = {p: v for p, v in far.items() if a not in p}
    for k, name in enumerate(names):
        if k in count:
            plain[name] = len(chars)
            chars.append(name)
    for k, name in enumerate(names):
        if k not in count:
            while k not in count:
                k = into[k]
            plain[name] = plain[names[k]]
    print("characters: %d different edges, %d kept, %d wrong points in %d cells of the table" % (len(names), len(count), wrong, PAGES * 64))
    return chars + [(0,) * 32] * (256 - len(chars)), [[[plain[c] for c in rels] for rels in page] for page in table]


# ---- the steps for an angle, as the C64 calculates them
def signed(v, bits=16):
    return (v + (1 << bits - 1)) % (1 << bits) - (1 << bits - 1)


def steps(a):
    w = a * 2 * math.pi / ANGLES
    c, s = math.cos(w), math.sin(w)
    r = lambda v, k=256: round(v * k)
    return dict(su=r(-s), sv=r(c), tu=r(c / TILT), tv=r(s / TILT), cos=r(c, 127), sin=r(s, 127), lcos=r(c * TILT, 127), lsin=r(s * TILT, 127), rot=-a // 2 % 32)


def place(step, k):
    """k steps from an entry -> which entry, class of the rest"""
    v = 128 + step * k
    return v >> 8, (v & 255) * SEVENTHS >> 8


def pattern(a):
    """For the columns and the rows: (entries in x and y, class)"""
    t = steps(a)

    def line(u, v, low, high):
        out = []
        for k in range(low, high):
            (iu, cu), (iv, cv) = place(u, abs(k)), place(v, abs(k))
            out.append((iu, iv, cu + 7 * cv) if k >= 0 else (-iu, -iv, 48 - cu - 7 * cv))
        return out
    return line(t["su"], t["sv"], -COLUMN, COLUMNS - COLUMN), line(-t["tu"], -t["tv"], -ROW, ROWS - ROW)


def anchor(px, py, a):
    """px, py: 1/32 texel from the middle of the world -> the entry, the fine scrolling"""
    t = steps(a)
    u, v = (px >> 8) + 64, (py >> 8) + 64
    fu, fv = (px & 255) - 128, (py & 255) - 128
    top = lambda p, q: p * q >> 8
    x = top(fv, t["cos"]) - top(fu, t["sin"])               # 1/16 point
    y = -top(fu, t["lcos"]) - top(fv, t["lsin"])
    good = lambda x, y: -56 <= x < 72 and -56 <= y < 72
    if not good(x, y):
        for du, dv in (1, 0), (-1, 0), (0, 1), (0, -1):
            x2, y2 = x + du * t["sin"] - dv * t["cos"], y + du * t["lcos"] + dv * t["lsin"]
            if good(x2, y2):
                x, y, u, v = x2, y2, u + du, v + dv
                break
    limit = lambda n: max(0, min(7, 71 - n >> 4))
    return u, v, limit(x), limit(y)


def picture(what, far, table, u, v, a):
    """-> 16 rows of 39 characters, how many of them were edges"""
    columns, rows = pattern(a)
    rot, out, edges = steps(a)["rot"], [], 0
    for ru, rv, rk in rows:
        for cu, cv, ck in columns:
            x, y = u + ru + cu, v + rv + cv
            if x < 0 or x > 127:                # the bytes "how far", of the row before when x < 0
                y, x = (y - 1, x + 128) if x < 0 else (y, x - 128)
                out.append(far[y][x] if 0 <= y < 128 else SEA)
                continue
            b = what[y][x] if 0 <= y < 128 else SEA
            if b >= 128:
                edges += 1
                d = b & 31
                b = table[(far[y][x] + near[ck][d] + near[rk][d] >> 1) - FIRST][b >> 6 & 1][(d + rot) % 32]
            out.append(b)
    return [bytes(out[r * COLUMNS:(r + 1) * COLUMNS]) for r in range(ROWS)], edges


SEGMENTS = [(0x75, 0xd0), (0xe0, 0xff)]         # pages for the map


def main():
    t = tracks.TRACKS[int(sys.argv[1]) - 1 if len(sys.argv) > 1 and sys.argv[1].isdigit() else 0]
    what, far = world(t)
    chars, table = characters()

    def write(name, data):
        with open(os.path.join(OUT, name), "wb") as f:
            f.write(bytes(data))
    write("ram_chars.bin", [sum(c[y * 4 + x] << 6 - 2 * x for x in range(4)) for c in chars for y in range(8)])
    pages = bytearray(256 * (PAGES + 1))
    for p in range(PAGES):
        for kind in (0, 1):
            for e in range(63):
                pages[p * 256 + 128 + 64 * kind + e] = table[p][kind][e % 32]
    for k in range(SEVENTHS ** 2):              # they lie in the lower halves, and are read with "what" (128 to 255) as the index
        for kind in (0, 1):
            for d in range(32):
                pages[(k >> 1) * 256 + (k & 1) * 32 + kind * 64 + d] = near[k][d]
    write("ram_tables.bin", pages[:256 * PAGES + 128])
    # the map: rows without anything are one page; before each group of pages must be one whose second half is sea
    empty = bytes(256)
    rows = [bytes(what[y]) + bytes(far[y]) for y in range(128)]
    order = [y for y in range(128) if any(rows[y])]
    where, segments = [None] * 128, []
    for first, end in SEGMENTS:
        some, order = order[:end - first - 1], order[end - first - 1:]
        if not segments:                        # the first page of all is the sea
            sea = first + 1
            some, order = some[:-1], some[-1:] + order
            data = empty * 2
        else:
            data = empty
        for y in some:
            where[y] = first + len(data) // 256
            data += rows[y]
        segments.append((first, data))
    if order:
        sys.exit("the map: %d rows too many" % len(order))
    page_of = [sea if p is None else p for p in where]
    with open(os.path.join(OUT, "ram_map.json"), "w") as f:
        json.dump([[first, data.hex()] for first, data in segments], f)
    with open(os.path.join(ROOT, "build", "rails", "track.json")) as f:
        way = json.load(f)
    n = way["n"]
    write("ram_way.bin", [min(range(0, n, 3), key=lambda i: (way["x"][i] - x * 32 - 16) ** 2 + (way["y"][i] - y * 32 - 16) ** 2) * 256 // n for y in range(32) for x in range(32)])
    byte = lambda k, v: "%s .byte %s\n" % (k, ",".join(str(b & 255) for b in v))
    all_steps = [steps(a) for a in range(ANGLES)]
    with open(os.path.join(OUT, "ram_tables.inc"), "w") as f:
        f.write("; made by turn/gen_ram.py\n")
        f.write(byte("page_of", page_of + [sea] * 128 + page_of[:COLUMNS]))
        for name in "su", "sv", "tu", "tv":
            values = [t[name] * (-1 if name[0] == "t" else 1) for t in all_steps]
            f.write(byte(name + "_lo", values) + byte(name + "_hi", [v >> 8 for v in values]))
        for name in "cos", "sin", "lcos", "lsin", "rot":
            f.write(byte("t_" + name, [t[name] for t in all_steps]))
        f.write(byte("off_u", [abs(place(t["su"], COLUMN)[0]) for t in all_steps]) + byte("off_v", [abs(place(t["sv"], COLUMN)[0]) for t in all_steps]))
        f.write(byte("other_lo", [(48 - k & 1) * 32 + 128 for k in range(49)]) + byte("other_hi", [FIRST + (48 - k >> 1) - 1 for k in range(49)]))     # of the class on the other side
        f.write(byte("near_lo", [(k & 1) * 32 + 128 for k in range(49)]) + byte("near_hi", [FIRST + (k >> 1) - 1 for k in range(49)]))
        f.write(byte("ground_of", [GROUND[c] for c in range(EDGES)]))
    with open(os.path.join(OUT, "ram_consts.inc"), "w") as f:
        f.write("; made by turn/gen_ram.py\nTABLES = $%04x\nTABLES_END = $%04x\nROAD_TO = %d\nSNOW_TO = %d\nMAP_AT = $%04x\n" % (FIRST * 256, FIRST * 256 + 256 * PAGES + 128, MIDDLE + BIAS + 2, MIDDLE + BIAS, SEGMENTS[0][0] * 256))
    print("map: %d rows, %d edges in it" % (sum(any(r) for r in rows), sum(b > 127 for r in what for b in r)))


if __name__ == "__main__":
    main()
