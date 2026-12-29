"""The title: colours of its own, the letters of the logo (sprites). python3 tools/title.py: how it should look, build/look_title.png. src/title.asm does the same."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

# All four tracks are seen at once, each in its own colours, so the title has other ones for some numbers
PALETTE = {3: (64, 206, 226), 4: (96, 98, 196), 6: (26, 52, 116), 10: (255, 214, 214), 11: (64, 56, 92), 14: (126, 148, 206), 15: (246, 172, 104)}
ROAD, WHITE, YELLOW = 11, 1, 7

LOGO = {
    "T": "########## ########## ########## ########## ...####... ...####... ...####... ...####... ...####... ...####... ...####... ...####... ...####... ...####... ...####...",
    "A": "...####... ..######.. .########. ####..#### ###....### ###....### ###....### ########## ########## ########## ###....### ###....### ###....### ###....### ###....###",
    "R": "########.. #########. ########## ###...#### ###....### ###....### ###...#### #########. ########.. #######... ###.####.. ###..####. ###...#### ###....### ###....###",
    "N": "###....### ####...### ####...### #####..### #####..### ######.### ###.##.### ###.###### ###..##### ###..##### ###...#### ###...#### ###....### ###....### ###....###",
    "C": "..#######. .######### ########## ####...### ###....... ###....... ###....... ###....... ###....... ###....... ###....... ####...### ########## .######### ..#######.",
    "E": "########## ########## ########## ###....... ###....... ###....... ########.. ########.. ########.. ###....... ###....... ###....... ########## ########## ##########"}


def logo():
    """96 x 21 points: 4 sprites"""
    rows = [[0] * 96 for _ in range(21)]
    x = 1
    for c in "TARN RACE":
        if c == " ":
            x += 5
            continue
        for y, line in enumerate(LOGO[c].split()):
            for i, p in enumerate(line):
                rows[y + 3][x + i + (14 - y) // 4] |= p == "#"
        x += 11
    assert x + 2 <= 96, x
    return rows


def sprites():
    rows = logo()
    out = []
    for s in range(4):
        for r in rows:
            for b in range(3):
                out.append(sum(r[s * 24 + b * 8 + i] << 7 - i for i in range(8)))
        out.append(0)
    return out


# What the first three get after the last race of the cup: a sprite with 12 x 21 points in its own colour (o), white (w) and dark (d)
CUP = """
..oooooooo..
oowoooooodoo
o.wooooood.o
o.wooooood.o
o.wooooood.o
oowoooooodoo
..wooooood..
..wooooood..
...wooood...
...wooood...
....wood....
.....od.....
.....od.....
.....od.....
....wood....
...wooood...
..dddddddd..
..dwwwwwwd..
..dddddddd..
.dddddddddd.
............"""


def cup():
    rows = CUP.split()
    assert len(rows) == 21 and all(len(r) == 12 for r in rows), [len(r) for r in rows]
    return [sum(".wod".index(r[4 * b + i]) << 6 - 2 * i for i in range(4)) for r in rows for b in range(3)] + [0]


def small(k, land):
    """The map of a track, 72 x 72 points: what most of 9 texels are. src/unpack.asm does it"""
    import gen
    ground, water = land
    kind = {gen.ROAD: ROAD, gen.ROAD2: ROAD, gen.RED: ROAD, gen.INK: WHITE, gen.WHITE: ROAD, gen.YELLOW: YELLOW, gen.ORANGE: YELLOW, gen.PINK: 2, gen.VIOLET: 2,
            gen.ICE: ground, gen.ICE2: ground, gen.AQUA: water, gen.TEAL: water}
    line = gen.PLAIN_TYPES[gen.PLAIN.index("line")]
    out = []
    for y in range(72):
        row = []
        for x in range(72):
            seen = []
            for j in range(3):
                for i in range(3):
                    u, v = (151 + 303 * (3 * x + i)) // 64, y // 18 * 256 + (151 + 303 * (3 * (y % 18) + j)) // 64
                    t, add = k["regions"][v // 256][k["rows"][v // 16][u // 16]]
                    seen.append(WHITE if (t, add) == line else kind[gen.COLOURS[gen.TILES[t][v % 16 * 16 + u % 16] + add] & 15])
            most = max(seen.count(c) for c in seen)
            row.append(next(c for i, c in enumerate(seen) if seen[:i + 1].count(c) == most))      # the first one to have so many
        out.append(row)
    return out


if __name__ == "__main__":
    import font
    import gen
    import tracks
    for i, c in PALETTE.items():
        gen.PALETTE[i] = c
    pic = [[0] * 320 for _ in range(200)]
    p, _, _ = gen.panorama()
    for y in range(56):
        sky = 6 if y < 16 else 4 if y < 32 else 15 
        for x in range(312):
            pic[y][x + 4] = (sky, 1, 12, 7 if y < 24 else 4)[p[y][(x + 200) // 2]]
    for y in range(56, 64):
        pic[y] = [3] * 320
    rows = logo()
    for dx, dy, c in (3, 3, 9), (0, 0, None):
        for y in range(42):
            for x in range(192):
                if rows[y // 2][x // 2]:
                    pic[4 + y + dy][64 + x + dx] = c or (7 if y < 24 else 8)
    top = 64
    def box(x, y, w, h, c):
        for j in range(h):
            for i in range(w):
                if i < 2 or j < 2 or i >= w - 2 or j >= h - 2:
                    pic[top + y + j][x + i] = c
    for t, track in enumerate(tracks.TRACKS):
        s = small(gen.track(track), track["land"])
        x0 = 4 + 80 * t
        box(x0 - 2, 1, 76, 76, 7 if t == 1 else 12)
        for y in range(72):
            for x in range(72):
                pic[top + 3 + y][x0 + x] = s[y][x]
    def text(x, y, words, c):
        d = font.data()
        for ch in words:
            for j in range(7):
                for i in range(5):
                    if d[font.code(ch) * 8 + j] >> 7 - i & 1:
                        pic[top + y + j][x + i] = c
            x += 6
    craft = gen.craft_picture(0)
    tint = {}, {8: 2, 7: 8, 6: 9}
    def ship(x, y, t, on):
        for j in range(24):
            for i in range(48):
                c = craft[j * 4 // 3][i * 4 // 3]
                if c:
                    pic[top + y + j][x + i] = t.get(c, c) if on else 11 if c != 9 else 9
    for n, x0, on in (1, 2, 0), (2, 162, 1):
        box(x0, 80, 156, 29, 7 if on else 12)
        for i in range(n):
            ship(x0 + 6 + 42 * i, 82, tint[i], on)
        text(x0 + (70 if n == 1 else 98), 91, "%d PLAYER" % n + "S" * (n - 1), 1 if on else 12)
    gen.save("look_title.png", pic, 3)
