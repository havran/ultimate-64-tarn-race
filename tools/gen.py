"""python3 tools/gen.py: makes build/*.bin and build/gen.inc: palette, tiles and map of the track, panorama, pictures of the hovercraft, tables.
python3 tools/gen.py --look also saves pictures of them (build/look_*.png)."""
import math
import os
import random
import struct
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import craft
import font
from tree import normal_of, dot

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUILD = os.path.join(ROOT, "build")
PALETTE = [(12, 8, 30), (255, 255, 255), (238, 36, 58), (44, 214, 232), (128, 66, 214), (0, 158, 214), (24, 84, 226), (255, 222, 36),
           (255, 128, 12), (38, 22, 66), (255, 92, 176), (92, 82, 128), (112, 102, 152), (214, 244, 255), (166, 218, 255), (112, 200, 255)]
TRANSPARENT, WHITE, RED, AQUA, VIOLET, TEAL, BLUE, YELLOW, ORANGE, INK, PINK, ROAD, ROAD2, ICE, ICE2, SKY = range(16)
LINES, HORIZON = 112, 8         # lines of the ground; the first one is so far below the horizon
EYE, FOCUS = 24, 192            # height of the eye in texels; 192 points = 45 degrees. floor.asm counts with 192
EYE_2, HORIZON_2, DOUBLE_2 = 16, 4, 40       # the same with two players: a lower camera, half of the lines for each
DOUBLE = 48                     # from this line on two lines are the same


def save(name, rows, zoom=1):
    data = b"".join((b"\0" + b"".join(bytes(PALETTE[c]) * zoom for c in row)) * zoom for row in rows)
    chunk = lambda k, b: struct.pack(">I", len(b)) + k + b + struct.pack(">I", zlib.crc32(k + b))
    with open(os.path.join(BUILD, name), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", len(rows[0]) * zoom, len(rows) * zoom, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(data, 9)) + chunk(b"IEND", b""))


# ---- the track: 64 x 64 tiles of 16 x 16 texels. The middle of the road goes through these points (in tiles)
WAY = [(10, 40), (10, 20), (17, 10), (29, 9), (36, 16), (33, 26), (24, 31), (24, 40), (34, 43), (43, 36), (45, 22), (50, 11), (56, 19), (56, 38), (50, 51),
       (36, 54), (20, 56), (11, 50)]
START_ROW = 39                  # the line lies in this row of tiles; one drives north there
HALF = 3.05                     # of the road
PADS = [(9, 27), (10, 27), (27, 8), (27, 9), (24, 35), (55, 27), (56, 27), (40, 53), (40, 54)]
RAMPS = [(27, 33), (27, 34), (55, 32), (56, 32)]     # the first two lie on the shore: a short cut over the lagoon
LAGOONS = [(23, 18, 7, 3.8), (16.6, 34, 2, 8), (33, 35, 3.7, 2.4), (19.3, 47.5, 3.2, 2.6), (49.8, 34, 2, 5.5)]     # middle, radii in tiles
FILLED = [(41.5, 11, 6, 5)]     # where two shores would meet: ice (middle, radius, how much)
BOXES = .13, .45, .78           # where on the way: 3 boxes side by side; items.asm knows how many
WAY_N = 40                     # on the way, for the rivals and for the laps; rivals.asm lets one leave out AHEAD of them


def curve():
    out, n = [], len(WAY)
    for i in range(n):
        a, b, c, d = (WAY[(i + k) % n] for k in (-1, 0, 1, 2))
        for s in range(40):
            t = s / 40
            out.append(tuple(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s_) * t * t + (3 * q - p - 3 * r + s_) * t ** 3) for p, q, r, s_ in zip(a, b, c, d)))
    return out


# ---- edges. A tile with an edge holds no colours, but how far each texel is along one of DIRS directions, STEP a texel. The type of a tile (the byte in
# the map) says which of these tiles it is and what must be added; the sum is a place in "ramp", which has the colours: road, kerb, ice, shore, water,
# and the same backwards. So an edge can have any place and nearly any direction, and curves are curves.
DIRS, STEP, KERB = 12, 1.3, 4
PLAIN = ("pad", "ramp", "line", "water", "ice", "ice2", "road")


def ramp():
    """-> 256 colours, where the transitions are (their middle; backwards ones have a !), where the colours of the plain tiles begin"""
    flat, out, at = 29, [], {}
    one = lambda c: c * 17
    def edge(name, colours):
        at[name] = len(out) + len(colours) / 2
        out.extend(one(c) for c in colours)
    kerb = lambda c: [c] * 5
    shore = [ICE2, ICE2, AQUA, AQUA]
    for colour, name, colours in ((ROAD, "red", kerb(RED)), (ICE, "shore", shore), (TEAL, "shore!", shore[::-1]), (ICE, "red!", kerb(RED)), (ROAD, "white", kerb(WHITE)),
                                  (ICE, "white!", kerb(WHITE)), (ROAD, "", [])):
        out.extend([one(colour)] * flat)
        if name:
            edge(name, colours)
    assert len(out) <= 240, len(out)
    return out + [0] * (240 - len(out)), at


def direction_tiles():
    tiles, lows = [], []
    for i in range(DIRS):
        w = math.pi * i / DIRS
        d = [[u * math.cos(w) + v * math.sin(w) for u in range(16)] for v in range(16)]
        lows.append(min(map(min, d)))
        tiles.append([round((x - lows[-1]) * STEP) for r in d for x in r])
        assert max(tiles[-1]) <= 28
    return tiles, lows


def fields():
    """For a point (in tiles): how far it is outside of the road, outside of the ice, and how far along the way (all in texels)"""
    way, rnd = curve(), random.Random(5)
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
            t = max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)))
            d = math.hypot(ax + dx * t - x, ay + dy * t - y)
            if d < best:
                best, s = d, along[i % len(way)]
        within = False                                  # of the track: there the water is only in LAGOONS
        for i in range(0, len(way), 8):
            (ax, ay), (bx, by) = way[i], way[(i + 8) % len(way)]
            if (ay > y) != (by > y) and x < ax + (y - ay) / (by - ay) * (bx - ax):
                within = not within
        water = -9
        if not within:
            shore = max(HALF + 1.7, 5.5 + .4 * sum(math.sin(x * a + y * b + c) for a, b, c in waves))
            water = max(best - shore, 3 - min(x, y, 64 - x, 64 - y)) - sum(h * max(0, 1 - math.hypot(x - a, y - b) / r) for a, b, r, h in FILLED)
        for cx, cy, rx, ry in LAGOONS:
            dx, dy = x - cx or .001, y - cy
            q = math.hypot(dx / rx, dy / ry)
            water = max(water, min(best - HALF - 1.65, (1 - q) * q / math.hypot(dx / rx ** 2, dy / ry ** 2)))
        return (best - HALF) * 16, water * 16, s
    return at


def texel(kind, u, v):
    """One texel of a plain tile: the colours of its two points"""
    noise = (u * 7 + v * 13 + (u * v) % 5) % 16
    if kind == "road":
        return (ROAD2, ROAD) if noise in (3, 11) else (ROAD, ROAD)
    if kind == "ice":
        return (ICE2, ICE) if noise == 5 else (ICE, ICE)
    if kind == "ice2":
        return (ICE2, ICE2) if (u - 5) ** 2 + (v - 9) ** 2 < 10 or (u - 12) ** 2 + (v - 4) ** 2 < 5 else (ICE, ICE)
    if kind == "water":
        a = v % 8 == int(2 + 1.6 * math.sin(u * math.pi / 8 + v // 8 * 2)) and (u + v // 8 * 7) % 16 < 9
        return (AQUA, AQUA) if a else (TEAL, TEAL)
    if kind == "pad":
        return (YELLOW, YELLOW) if (v + abs(2 * u - 15) // 2) % 8 < 4 else (ORANGE, ORANGE)
    if kind == "ramp":
        return (WHITE, WHITE) if v % 8 < 2 else (PINK, PINK) if v % 8 < 5 else (VIOLET, VIOLET)
    if kind == "line":
        return (WHITE, WHITE) if (u // 4 + v // 4) % 2 else (INK, INK)


def tiles_and_map():
    colours, at = ramp()
    codes = {}
    tiles = []
    for name in PLAIN:                                  # their texels are places in the ramp too, the last 16
        tiles.append([240 + codes.setdefault(c[0] | c[1] << 4, len(codes)) for v in range(16) for u in range(16) for c in [texel(name, u, v)]])
    assert len(codes) <= 16, len(codes)
    colours += list(codes) + [0] * (16 - len(codes))
    turned, lows = direction_tiles()
    tiles += turned
    field, rnd = fields(), random.Random(3)
    want, rows = {}, [[None] * 64 for _ in range(64)]
    grid = [(u, v) for u in range(0, 16, 3) for v in range(0, 16, 3)]
    for y in range(64):
        for x in range(64):
            f = [field(x + (u + .5) / 16, y + (v + .5) / 16) for u, v in grid]
            if (x, y) in PADS or (x, y) in RAMPS:
                rows[y][x] = PLAIN.index("pad" if (x, y) in PADS else "ramp")
                continue
            edge = None
            for k, half in (0, KERB / 2), (1, 1.6):
                d = [p[k] for p in f]
                if min(d) < half and max(d) > -half:
                    assert edge is None, "two edges in the tile %d, %d" % (x, y)
                    edge = k, d
            if edge is None:
                n = "road" if f[0][0] < 0 else "water" if f[0][1] > 0 else "ice2" if rnd.random() < .3 else "ice"
                rows[y][x] = PLAIN.index("line" if n == "road" and y == START_ROW and x < 20 else n)
                continue
            k, d = edge                                 # the plane that fits best: a * u + b * v + c
            mean = sum(d) / len(d)
            m = sum(u for u, _ in grid) / len(grid)
            q = sum((u - m) ** 2 for u, _ in grid)
            a, b = sum((u - m) * e for (u, _), e in zip(grid, d)) / q, sum((v - m) * e for (_, v), e in zip(grid, d)) / q
            size = math.hypot(a, b)
            a, b, mean = a / size, b / size, mean / size
            w = round(math.atan2(b, a) / math.pi * DIRS) % (2 * DIRS)
            back = w >= DIRS
            i = w % DIRS
            name = "shore" if k else ("red", "white")[int(f[14][2] / 16) % 2]
            # what must be added so that the middle of the tile is right
            middle = m * math.cos(math.pi * i / DIRS) + m * math.sin(math.pi * i / DIRS) - lows[i]
            place = at[name + "!" * back] + STEP * (-mean if back else mean) - middle * STEP
            want.setdefault((i, name + "!" * back), []).append((place, x, y))
    regions = []                                        # 16 rows of tiles each, with 256 types of their own; the plain ones are the same in all
    for r in range(4):
        types = [(i, 0) for i in range(len(PLAIN))]
        for wide in range(0, 30):                       # near ones become the same type, until there are few enough
            groups = []
            for (i, name), places in sorted(want.items()):
                for place, x, y in sorted(p for p in places if p[2] // 16 == r):
                    if groups and groups[-1][0] == i and groups[-1][2] == name and place - groups[-1][1][0][0] <= .5 + wide * (.4 if "shore" in name else .15):
                        groups[-1][1].append((place, x, y))
                    else:
                        groups.append((i, [(place, x, y)], name))
            if len(groups) + len(types) <= (224, 224, 240, 224)[r]:             # what is left at the ends: main.asm, times_l
                break
        else:
            sys.exit("too many types")
        for i, places, _ in groups:
            c = max(0, min(255 - max(turned[i]), round((places[0][0] + places[-1][0]) / 2)))
            for _, x, y in places:
                rows[y][x] = len(types)
            types.append((len(PLAIN) + i, c))
        print("rows %d: %d edges, %d types, kerbs up to %.1f texels apart are one" % (16 * r, sum(len(g[1]) for g in groups), len(types), (.5 + wide * .15) / STEP))
        regions.append(types + [(0, 0)] * (256 - len(types)))
    return tiles, rows, regions, colours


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
    tiles, rows, types, colours = tiles_and_map()
    assert len(tiles) <= 19
    write("tiles.bin", sum(tiles, []))
    write("map.bin", [t for r in rows for t in r])
    write("types.bin", colours + [0x23 + t for r in types for t, _ in r] + [c for r in types for _, c in r])
    p, chars, cells = panorama()
    letters = font.data()
    assert len(letters) <= 48 * 8
    signs = [[0xff] * 8, [0, 0, 0, 0, 0, 0x30, 0x30, 0], [0, 0x30, 0x30, 0, 0x30, 0x30, 0, 0], [2, 4, 8, 16, 32, 64, 128, 0],
             [0, 0x7e, 0x7e, 0x7e, 0x7e, 0x7e, 0x7e, 0], [0, 0, 0, 0x7c, 0, 0, 0, 0], [0x10, 0x10, 0x10, 0x10, 0x10, 0, 0x10, 0]]
    font_all = (letters + [0] * 384)[:384] + sum(signs, [])                    # 48 ... : full, ".", ":", "/", bar, "-", "!"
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
    way = curve()
    ends = [0]                                                       # points on the way, all as far from each other
    for a, b in zip(way, way[1:] + way[:1]):
        ends.append(ends[-1] + math.dist(a, b))
    points = [way[next(i for i, e in enumerate(ends) if e >= (k + .5) * ends[-1] / WAY_N) % len(way)] for k in range(WAY_N)]
    bad = [(x + .5, y + .5) for x, y in PADS + RAMPS] + [WAY[0]]
    boxes = []
    for part in BOXES:
        k = next(i for i, e in enumerate(ends) if e >= part * ends[-1])
        while min(math.dist(way[k], q) for q in bad) < 5:
            k += 1
        (ax, ay), (bx, by) = way[k], way[(k + 1) % len(way)]
        size = math.dist((ax, ay), (bx, by))
        boxes += [(ax - (by - ay) / size * side, ay + (bx - ax) / size * side) for side in (-1.8, 0, 1.8)]
    s = [min(65535, round(2 * EYE * 4096 / (y + HORIZON + (.5 if y >= DOUBLE else 0)))) for y in range(LINES)]
    s2 = [min(65535, round(2 * EYE_2 * 4096 / (y + HORIZON_2 + (1 if y >= DOUBLE_2 else .5)))) for y in range(LINES // 2)] + [0] * (LINES // 2)
    assert max(s + s2) < 8 * 4096
    write("scale_2.bin", [v & 255 for v in s2] + [v >> 8 for v in s2])
    with open(os.path.join(BUILD, "gen.inc"), "w") as f:
        f.write("CRAFT_TOP = %d\nLINES = %d\nDOUBLE = %d\nHORIZON_1 = %d\nEYE_1 = %d\nDOUBLE_2 = %d\nHORIZON_2 = %d\nEYE_2 = %d\nWAY_N = %d\nSTART_LINE = %d\n" % (CRAFT_TOP, LINES, DOUBLE, HORIZON, EYE, DOUBLE_2, HORIZON_2, EYE_2, WAY_N, START_ROW * 4 + 2))
        f.write("T_PAD = 0\nT_RAMP = 1\n")
    with open(os.path.join(BUILD, "scale.inc"), "w") as f:
        f.write(lines("scale_l", [v & 255 for v in s]) + lines("scale_h", [v >> 8 for v in s]))
    with open(os.path.join(BUILD, "way.inc"), "w") as f:
        f.write(lines("way_x", [round(x * 4) for x, _ in points]) + lines("way_y", [round(y * 4) for _, y in points]))
        f.write(lines("box_x", [round(x * 4) for x, _ in boxes]) + lines("box_y", [round(y * 4) for _, y in boxes]))
    with open(os.path.join(BUILD, "palette.inc"), "w") as f:
        f.write(lines("palette", [v for c in PALETTE for v in c]))
    print("%d tiles, %d characters in the panorama, lap %d texels" % (len(tiles), len(chars), 16 * sum(math.dist(a, b) for a, b in zip(way, way[1:] + way[:1]))))
    if "--look" in sys.argv:
        type_at = lambda x, y: types[y // 256][rows[y // 16][x // 16]]
        dot_at = lambda x, y: colours[tiles[type_at(x, y)[0]][y % 16 * 16 + x % 16] + type_at(x, y)[1]] & 15
        save("look_map.png", [[dot_at(x, y) for x in range(1024)] for y in range(1024)])
        save("look_sky.png", [[(BLUE if y < 24 else SKY, WHITE, ROAD2, (YELLOW if y < 24 else VIOLET))[c] for c in r for _ in (0, 1)] for y, r in enumerate(p)])
        save("look_craft.png", [sum((pic[y] for pic in pics), []) for y in range(32)], 4)


if __name__ == "__main__":
    main()
