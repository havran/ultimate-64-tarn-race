"""The title, the same as that of the 3D race (../tools/title.py): mountains, the logo, the four tracks side by side, two boxes. python3 tools/title.py: build/look_title.png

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


def framed(row, col, back):
    """Is this cell a part of a frame of the title?"""
    box = row - BOXES // 8
    return box in (0, 3) or col % 20 in (0, 19) and box > 0 or box < 0 and (row in (8, 17) or col % 10 in (0, 9) and 8 < row < 17)


def cells(pic, last=22, boxes=BOXES, framed=framed):
    """-> bitmap (22 rows), screen, colours. Frames have their colour in the upper half of "screen" (01), black in the lower one"""
    bits, screen, colours, lost = [], [], [], 0
    for row in range(last):
        for col in range(40):
            back = region(row * 8, boxes)
            here = [pic[row * 8 + v][col * 4 + u] for v in range(8) for u in range(4)]
            n = collections.Counter(c for c in here if c != back)
            for c in YELLOW, WHITE:                     # small things count more
                if c in n and 9 <= row <= 16 and boxes == BOXES:
                    n[c] += 6
            order = [c for c, _ in n.most_common(3)]
            if framed(row, col, back):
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


VIEW_ROWS, VIEW_COLS = 4, 7         # a picture in a box of the launcher
BOX_ROW, BOX_COLS = 9, (1, 11, 21, 31)      # the frames: 9 columns, 6 rows


def place(u, v):
    """The same bend for all pictures: we are at 0, 0 and drive to the right, the way turns left. A unit is a line of the screen"""
    bend = max(u - 2, 0)
    off = (v - bend * bend / 38) / (1 + (bend / 19) ** 2) ** .5
    if abs(off) < 8.5:
        return ROAD
    return BLUE if off < -21 or off > 27 else WHITE


SMALL_CRAFT = """
.....333333.....
.1..33133333..1.
.1.3313333333.1.
.77777777777777.
7777777777777777
7777777777777777
8888888888888888
8877788888877788
8888888888888888
.88888888888888.
..888888888888.."""


def views():
    """From above; from above and we always look up; from behind; from behind with the colours of the evening, for 64 MHz. 28 x 32 points each, cut out of 40"""
    W, H = 40, VIEW_ROWS * 8
    above, turned, behind = ([[WHITE] * W for _ in range(H)] for _ in range(3))
    art = [[int(c.replace(".", "0"), 16) for c in row] for row in ABOVE.split()]
    sky = panorama()

    def craft(u, v):                                    # u to its nose
        x, y = round(u / 2 * 1.5 + 13), round(v * 1.5 + 7.5)
        return art[y][x] if 0 <= y < 16 and 0 <= x < 24 else 0

    for y in range(H):
        for x in range(W):
            px, py = 2 * x + 1 - W, H / 2 - y - .5
            u, v = px + 18, py + 3
            above[y][x] = craft(u, v) or place(u, v)
            u, v = py + 5, -px - 4
            turned[y][x] = craft(u, v) or place(u, v)
            if y < 12:
                behind[y][x] = (SKY, WHITE, GREY, PURPLE)[sky[30 + 2 * y][2 * x - 8]]
            else:
                far = 90 / (y - 10.5)
                behind[y][x] = place(far - 8, -px * far / 19)
    for y, row in enumerate(SMALL_CRAFT.split()):
        for x, c in enumerate(row):
            if c != ".":
                behind[H - 14 + y][12 + x] = int(c, 16)
    cut = lambda view, x: [row[x:x + VIEW_COLS * 4] for row in view]
    evening = [[(ORANGE if y < 5 else YELLOW) if c == SKY else c for c in row] for y, row in enumerate(behind)]
    return cut(above, 3), cut(turned, 6), cut(behind, 6), cut(evening, 6)


def launcher(cols=BOX_COLS, pictures=(0, 1, 2, 3)):
    """The first screen of the cartridge (src/cart.asm) or of the disk (three boxes): the same mountains and boxes, 15 rows. -> what stands in its second bank, whole pages:
    the bitmap, the screen with the colours of the texts, the colours of the characters; for each of the four rows in the boxes 40 bytes as they are when chosen and 40 when not: screen, then colours; sprites"""
    pic = [row[:] for row in points()[:64]] + [[BLACK] * 160 for _ in range(136)]
    for c0, view in zip(cols, [views()[i] for i in pictures]):
        frame(pic, 4 * c0 + 2, 8 * BOX_ROW + 4, 4 * VIEW_COLS + 4, 40, GREY)
        for y, row in enumerate(view):
            pic[8 * BOX_ROW + 8 + y][4 * c0 + 4:4 * c0 + 4 + len(row)] = row
    last = BOX_ROW + VIEW_ROWS + 2
    bits, screen, colours = cells(pic, last, 8 * BOX_ROW, lambda row, col, back: row in (BOX_ROW, last - 1) or row >= BOX_ROW and not any(c < col <= c + VIEW_COLS for c in cols))
    screen += [0xc0] * 40 + [0xf0] * 40 + [0] * 40 + [0x50] * 80 + [0] * 40 + [0x70] * 40 + [0x10] * 120     # the texts: names, needs, what is found, keys (_rows in cart.asm)
    page = lambda data, n: data + [0] * (n * 256 - len(data))
    rows = range(BOX_ROW + 1, BOX_ROW + 1 + VIEW_ROWS)
    dim = {BLACK: BLACK, WHITE: GREY, ROAD: ROAD, BLUE: BLACK, YELLOW: 15, ORANGE: GREY, SKY: GREY, PURPLE: ROAD, GREY: GREY, CYAN: 15, RED: ROAD}
    boxes = [b for r in rows for b in screen[40 * r:40 * r + 40] + [dim[v >> 4] << 4 | dim[v & 15] for v in screen[40 * r:40 * r + 40]]]
    boxes += [b for r in rows for b in colours[40 * r:40 * r + 40] + [dim[v & 15] for v in colours[40 * r:40 * r + 40]]]
    assert len(boxes) == 640
    return page(bits, 19) + page(screen, 4) + page(colours, 4) + [0] * 128 + boxes + sprites()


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
    data = launcher()
    pic = [[BLACK] * 160 for _ in range(200)]
    for row in range(15):
        for col in range(40):
            i = row * 40 + col
            for off in range(1 if row < 10 or row > 13 else 2):     # below: as they look when they are not chosen
                at = 0x1b80 + 80 * (row - 10) + 40 + col
                s, c = (data[0x1300 + i], data[0x1700 + i]) if not off else (data[at], data[at + 320])
                four = region(row * 8, 72), s >> 4, s & 15, c
                for v in range(8):
                    for u in range(4):
                        pic[row * 8 + v + 48 * off][col * 4 + u] = four[data[8 * i + v] >> 6 - 2 * u & 3]
    look("look_launcher.png", pic)
    import gen
    print([len(gen.packed("title_%d" % (i + 1), p)) for i, p in enumerate(parts())])
