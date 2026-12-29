"""The title, the same as that of the 3D race (../tarn-race/tools/title.py): mountains, the logo, the four tracks side by side, two boxes. python3 tools/title.py: build/look_title.png

A multicolour bitmap in the colours of the C64: 160 x 200 points, in each cell of 4 x 8 three free colours and one for the whole region:
lines 0 to 63 white, 64 to 175 the grey of the road; below them three rows of hires text that the program writes. The logo are sprites."""
import collections
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ground
import tracks

BLACK, WHITE, CYAN, PURPLE, BLUE, YELLOW, ORANGE, RED, DARK, GREY, SKY = 0, 1, 3, 4, 6, 7, 8, 10, 11, 12, 14
ROAD = DARK
PAGE = 0x400            # screen, colours, sprites: in the packed bytes one behind the other
BANDS = (16, BLUE), (32, SKY), (56, RED)      # the sky: until line, colour
LOGO_Y = 4

LETTERS = {
    "T": "########## ########## ########## ########## ...####... ...####... ...####... ...####... ...####... ...####... ...####... ...####... ...####... ...####... ...####...",
    "A": "...####... ..######.. .########. ####..#### ###....### ###....### ###....### ########## ########## ########## ###....### ###....### ###....### ###....### ###....###",
    "R": "########.. #########. ########## ###...#### ###....### ###....### ###...#### #########. ########.. #######... ###.####.. ###..####. ###...#### ###....### ###....###",
    "N": "###....### ####...### ####...### #####..### #####..### ######.### ###.##.### ###.###### ###..##### ###..##### ###...#### ###...#### ###....### ###....### ###....###",
    "C": "..#######. .######### ########## ####...### ###....... ###....... ###....... ###....... ###....... ###....... ###....... ####...### ########## .######### ..#######.",
    "E": "########## ########## ########## ###....... ###....... ###....... ########.. ########.. ########.. ###....... ###....... ###....... ########## ########## ##########"}

CRAFT = """
..........1111..........
.........333333.........
..11....33133333....11..
..11...3313333333...11..
..11...3333333333...11..
..11777777777777777711..
..11777777777777777711..
.7777777777777777777777.
.8888888888888888888888.
.888....88888888....888.
.88..77..888888..77..88.
.888....88888888....888.
.8888888888888888888888.
.6666666666666666666666.
..66666666666666666666..
...666666666666666666..."""
CUP = """
..77777777..
7717777778.7
7.177777.8.7
7.17777778.7
7.17777778.7
771777777887
..17777778..
...177778...
....1778....
.....78.....
.....78.....
....1778....
...177778...
..88888888..
..81111118..
.8888888888."""


ABOVE = """
.......7777.............
.......777777...........
......77777777..........
......771177777.........
......7711771777........
......77117711777.......
......771177111777......
......7711771117777.....
......7711771117777.....
......771177111777......
......77117711777.......
......7711771777........
......771177777.........
......77777777..........
.......777777...........
.......7777............."""


def panorama():
    """160 x 56 points: 0 sky, 1 snow and clouds, 2 the bright side of a mountain, 3 the dark one"""
    W = 160
    p = [[0] * W for _ in range(56)]

    def mountain(x, top, snow):
        for y in range(top, 56):
            w = (y - top) // 2 + 1
            for i in range(-w, w):
                p[y][(x + i) % W] = 1 if y < top + snow and (y < top + snow - 4 or (i & 3) < 2) else 2 if i >= 0 else 3
    for x in range(0, 160, 20):                         # far, low ones first
        mountain(x + x * 7 % 9, 40, 8)
    for x, top in (8, 32), (40, 40), (74, 24), (104, 40), (128, 32), (154, 24):
        mountain(x, top, 12 if top < 40 else 8)
    for cx, cy, r in (118, 14, 12), (22, 12, 7):        # two planets
        for y in range(56):
            for x in range(-20, 20):
                if (x * 2) ** 2 + (y - cy) ** 2 < r * r:
                    p[y][cx + x] = 1 if (x * 2 + r // 3) ** 2 + (y - cy + r // 3) ** 2 < r * r // 5 else 3 if x * 2 + y - cy < r * .6 else 2
    for cx, cy in (44, 4), (142, 20), (90, 36), (4, 26):        # clouds
        for y in range(6):
            for x in range((3 - abs(y - 3)) * -5 - 6, (3 - abs(y - 3)) * 5 + 6):
                if p[cy + y][(cx + x) % W] == 0:
                    p[cy + y][(cx + x) % W] = 1
    return p


def small(i):
    """A track, 32 x 64 points: what most of 8 characters are"""
    k, look = ground.track(i), ground.LOOKS[i]
    counts = [collections.Counter(p for r in ground.rows_of(c) for p in r) for c in k["chars"]]
    rows, line = k["rows"], k["chars"].index(ground.LINE[0])
    out = []
    for y in range(64):
        out.append([])
        for x in range(32):
            here = [rows[2 * y + v][4 * x + u] for v in range(2) for u in range(4)]
            c = sum((counts[n] for n in here), collections.Counter())
            c[ground.ICE] += c[ground.KERB]                 # its other half is as white as the ice
            c[ground.ROAD] = c[ground.ROAD] * 3 // 2        # or the narrow ones have holes
            out[-1].append(WHITE if here.count(line) > 3 else (ROAD, look[1], look[2])[max(range(3), key=lambda n: c[n])])
    for x, y in k["boxes"]:
        for v in range(2):
            out[y // 2 + v][x // 4] = YELLOW
    return out


FRAME = 4               # lines from a map to its frame
CARDS = 72              # line where the maps begin
BOXES = 144


def frame(pic, x, y, w, h, c):
    for v in range(h):
        for u in range(w):
            if u == 0 or u == w - 1 or v < 2 or v >= h - 2:
                pic[y + v][x + u] = c


def write(pic, x, y, words, c):
    import font
    data = font.data()
    for ch in words:
        for v in range(7):
            for u in range(5):
                if data[font.code(ch) * 8 + v] >> 7 - u & 1:
                    pic[y + v][x + u] = c
        x += 6


def two_boxes(pic, top, what):
    for x0, (art, x, words) in zip((0, 80), what):
        frame(pic, x0 + 2, top + 2, 76, 28, GREY)
        for y, row in enumerate(art.split()):
            for u, v in enumerate(row):
                pic[top + 8 + y][x0 + 8 + u] = int(v.replace(".", "0"), 16)
        write(pic, x0 + x + 4, top + 13, words, WHITE)


def points():
    """What stands there at the start: the first track is chosen"""
    pic = [[BLACK] * 160 for _ in range(200)]
    for y, row in enumerate(panorama()):
        sky = next(c for end, c in BANDS if y < end)
        for x, v in enumerate(row):
            pic[y][x] = (sky, WHITE, GREY, PURPLE if y >= 16 else SKY)[v]
    for y in range(56, 64):
        pic[y] = [CYAN] * 160
    for t in range(4):
        x0 = 40 * t + 4
        for y, row in enumerate(small(t)):
            pic[CARDS + y][x0:x0 + 32] = row
        frame(pic, x0 - 2, CARDS - FRAME, 36, 64 + 2 * FRAME, GREY)
    two_boxes(pic, BOXES, ((CRAFT, 32, "1 RACE"), (CUP, 24, "THE CUP")))
    return pic


def region(y, boxes=BOXES):
    return WHITE if y < 64 else ROAD if y < boxes else BLACK


def near(a, b):
    return sum((u - v) ** 2 for u, v in zip(ground.C64[a], ground.C64[b]))


def cells(pic, last=22, boxes=BOXES):
    """-> bitmap (22 rows), screen, colours. Frames have their colour in the upper half of "screen" (01), black in the lower one"""
    bits, screen, colours, lost = [], [], [], 0
    for row in range(last):
        for col in range(40):
            back = region(row * 8, boxes)
            here = [pic[row * 8 + v][col * 4 + u] for v in range(8) for u in range(4)]
            n = collections.Counter(c for c in here if c != back)
            for c in YELLOW, WHITE:                     # small things count more
                if c in n and 9 <= row <= 16 and box < 0:
                    n[c] += 6
            order = [c for c, _ in n.most_common(3)]
            box = row - boxes // 8
            if box in (0, 3) or col % 20 in (0, 19) and box > 0 or box < 0 and (row in (8, 17) or col % 10 in (0, 9) and 8 < row < 17):
                order = [GREY, BLACK] if back else [GREY]
            order += [0] * (3 - len(order))
            use = {c: i + 1 for i, c in reversed(list(enumerate(order)))} | {back: 0}
            for c in set(here) - set(use):
                lost += here.count(c)
                use[c] = use[min(use, key=lambda k: near(k, c))]
            bits += [sum(use[here[4 * v + u]] << 6 - 2 * u for u in range(4)) for v in range(8)]
            screen.append(order[0] << 4 | order[1])
            colours.append(order[2])
    print("the title: %d points have another colour than wanted" % lost)
    return bits, screen, colours


def logo():
    rows = [[0] * 96 for _ in range(21)]
    x = 1
    for c in "TARN RACE":
        if c == " ":
            x += 5
            continue
        for y, line in enumerate(LETTERS[c].split()):
            for i, p in enumerate(line):
                rows[y + 3][x + i + (14 - y) // 4] |= p == "#"
        x += 11
    return rows


def sprites():
    rows = logo()
    return [b for s in range(4) for b in [sum(r[s * 24 + 8 * k + i] << 7 - i for i in range(8)) for r in rows for k in range(3)] + [0]]


DIM = {0: 0, YELLOW: GREY, WHITE: GREY, CYAN: GREY, ORANGE: DARK, BLUE: DARK, GREY: GREY, DARK: DARK}


def parts():
    """-> bytes for tools/pack.rs: the bitmap in three parts; screen, colours, sprites, and rows 19 and 20 as they look when they are not chosen"""
    bits, screen, colours = cells(points())
    text = [0x10] * 80 + [0x70] * 40
    on = screen[760:840] + colours[760:840]
    dim = dimmed(screen[760:840], colours[760:840])
    return bits[:2560], bits[2560:5760], bits[5760:], (screen + text + [0] * 24 + colours + [0] * 144 + sprites() + on + dim)


def dimmed(screen, colours):
    return [DIM[v >> 4] << 4 | DIM[v & 15] for v in screen] + [DIM[v] for v in colours]


def launcher():
    """The first screen of the cartridge (src/cart.asm): the same mountains and two boxes, 13 rows. -> bitmap, screen, colours, rows 10 and 11 chosen and not chosen, sprites"""
    pic = [row[:] for row in points()[:64]] + [[BLACK] * 160 for _ in range(136)]
    two_boxes(pic, 72, ((CRAFT, 36, "IN 3D"), (ABOVE, 36, "IN 2D")))
    bits, screen, colours = cells(pic, 13, 72)
    return bits + screen + colours + screen[400:480] + colours[400:480] + dimmed(screen[400:480], colours[400:480]) + sprites()


def look(name, pic):
    out = [[ground.C64[c] for c in row for _ in range(2)] for row in pic]
    rows = logo()
    for d, tint in (3, BLACK), (0, None):
        for y in range(42):
            for x in range(192):
                if rows[y // 2][x // 2]:
                    out[LOGO_Y + y + d][64 + x + d] = ground.C64[tint if tint is not None else YELLOW if y < 20 else ORANGE]
    ground.save(name, out, 3)


if __name__ == "__main__":
    pic = points()
    bits, screen, colours = cells(pic)
    for row in range(22):
        for col in range(40):
            i = row * 40 + col
            four = region(row * 8), screen[i] >> 4, screen[i] & 15, colours[i]
            for v in range(8):
                for u in range(4):
                    pic[row * 8 + v][col * 4 + u] = four[bits[8 * i + v] >> 6 - 2 * u & 3]
    look("look_title.png", pic)
    import gen
    print([len(gen.packed("title_%d" % (i + 1), p)) for i, p in enumerate(parts())])
