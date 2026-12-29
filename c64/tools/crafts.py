"""The hovercraft seen from above: sprites in multicolour, 32 directions, 0 = to the north, then to the right. python3 tools/crafts.py: build/look_crafts.png"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ground import C64, save

TURNS = 32
CLEAR, DARK, OWN, LIGHT = range(4)          # bit pairs: $d025, the colour of the sprite, $d026
S = 6                                       # looked at so many times in a point


def inside(p, x, y):
    n = 0
    for (ax, ay), (bx, by) in zip(p, p[1:] + p[:1]):
        if (ay > y) != (by > y) and x < ax + (y - ay) / (by - ay) * (bx - ax):
            n += 1
    return n % 2


mirror = lambda half: half + [(-x, y) for x, y in half[::-1]]
HULL = mirror([(1.4, -10.5), (4.4, -4.6), (6.7, 2), (6.7, 9), (2.6, 9), (2, 7.4)])
DECK = mirror([(.8, -8.8), (2.8, -4.2), (5, 2.2), (5, 7.4), (1.6, 7.4), (1.2, 5.8)])
CABIN = mirror([(1.4, -1.6), (2.1, .6), (2.1, 4), (1.6, 4.8)])
GLASS = mirror([(1.6, -3.4), (2, -1.2)])
FLAMES = [[(s * a, b) for a, b in ((2.2, 9), (6.4, 9), (4.2, 13.5))] for s in (1, -1)]
SHAPES = [(HULL, DARK), (DECK, OWN), (CABIN, LIGHT), (GLASS, DARK)]


def picture(turn, flames=False, size=1.0):
    """21 rows of 12 points"""
    w = 2 * math.pi * turn / TURNS
    shapes = ([(f, LIGHT) for f in FLAMES] if flames else []) + SHAPES
    rows = []
    for y in range(21):
        row = []
        for x in range(12):
            votes = [0] * 4
            for i in range(S):
                for j in range(S):
                    u, v = (2 * (x + (i + .5) / S) - 12) / size, (y + (j + .5) / S - 10.5) / size
                    u, v = u * math.cos(w) + v * math.sin(w), v * math.cos(w) - u * math.sin(w)
                    c = CLEAR
                    for p, k in shapes:
                        if inside(p, u, v):
                            c = k
                    votes[c] += 1
            row.append(CLEAR if votes[CLEAR] * 1.9 > S * S else max((1, 2, 3), key=lambda c: votes[c] * (1, .8, 1.1, 1.1)[c]))
        rows.append(row)
    return rows


def sprite(rows):
    out = []
    for r in rows:
        n = 0
        for c in r:
            n = n << 2 | c
        out += n.to_bytes(3, "big")
    return bytes(out) + b"\0"


def hires(text):
    return bytes(v for r in text.split() for v in int(r.replace(".", "0").replace("#", "1"), 2).to_bytes(3, "big")) + b"\0"


SHADOW = hires("\n".join("".join("#" if ((x - 11.5) / 7) ** 2 + ((y - 10) / 6) ** 2 < 1 and (x + y) % 2 else "." for x in range(24)) for y in range(21)))
SHOT = hires("\n".join("".join("#" if (x - 11.5) ** 2 + (y - 10) ** 2 < 14 else "." for x in range(24)) for y in range(21)))
BLOCKS = dict(normal=0, flames=32, high=64, none=96, shadow=97, shot=98)


def blocks():
    out = b"".join(sprite(picture(i, f, z)) for f, z in ((False, 1), (True, 1), (False, 1.16)) for i in range(TURNS))
    return out + bytes(64) + SHADOW + SHOT


if __name__ == "__main__":
    rows = [[C64[11]] * (16 * 26) for _ in range(8 * 23)]
    for n in range(4 * TURNS):
        pic = picture(n % 32, n // 32 == 1, 1.16 if n // 32 == 2 else 1)
        own = (8, 2, 5, 7, 4, 3, 13, 10)[n % 8] if n // 32 == 3 else 8
        for y in range(21):
            for x in range(24):
                c = pic[y][x // 2]
                if c:
                    rows[n // 16 * 23 + y][n % 16 * 26 + x] = C64[(0, 0, own, 1)[c]]
    save("look_crafts.png", rows, 3)
