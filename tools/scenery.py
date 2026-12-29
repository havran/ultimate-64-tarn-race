"""What stands beside the road: its pictures and its places. python3 tools/scenery.py: all pictures, build/look_scenery.png, and where they are, build/look_places_*.png

A picture has up to 24 x 24 cells of 3/4 texel (with two players 1/2), one letter each, "." is nothing. Low ones only: the ground picture ends below the horizon, and nothing may be higher than
the eye (24 texels). The program (things.asm) has them as columns: runs from the ground up, a byte each: length * 16 + colour, 0 ends the column. Equal columns are there once."""
import math
import os
import random

LETTERS = ".WRAVTBYOKPgGIiS"
CELLS = 24
MOST = 48                       # places on a track
ACTORS, OBJECTS, BOXES = 10, 13, 9       # main.asm, items.asm
LAND, WATER = 0, 1

mirror = lambda half: [r + r[::-1] for r in half]


def arrows():
    """A board that points to the right; to the left it is the same one turned round"""
    rows = ["K" * 22]
    for y in range(9):
        off = min(y, 8 - y)
        rows.append("K" + "".join("W" if (x - off) % 7 < 3 and 0 <= x - off < 17 else "R" for x in range(20)) + "K")
    return rows + ["K" * 22] + ["...KK............KK..."] * 3


def flag():
    rows = []
    for y in range(20):
        cloth = "".join("KW"[(x // 2 + (y - 1) // 2) % 2] for x in range(12)) if 1 <= y < 9 else "." * 12
        rows.append(("Y" if y == 0 else "G") + "K" + cloth)
    return rows


PICTURES = dict(
    box=mirror([".KKKK", "KYYYY", "KYPPP", "KYPPW", "KYPWW", "KYPWW", "KYPPW", "KYPPP", "KYYYY", ".KKKK"]),
    mine=mirror(["....K", "...KR", "..KKK", ".KKOK", "KKKKK", ".KKKK"]),
    lit=mirror(["....W", "...WR", "..KKK", ".KKOK", "KKKKK", ".KKKK"]),
    shot=mirror([".KK", "KRR", "KRY", "KRY", "KRR", ".KK"]),
    arrows=arrows(),
    flag=flag(),
    # LAGOON LOOP
    buoy=mirror(["....K", "....Y", "...KY", "...KR", "...RR", "...WW", "..KWW", "..RRR", "..RRR", ".KWWW", ".WWWW", "KRRRR", "KKKKK", ".AAAA"]),
    snowman=mirror(["...KKK", "...KKK", "..KKKK", "..iWWW", "..iWKW", "..iWWO", "...iWW", ".RRRRR", ".iWWWW", "iWWWWK", "iWWWWW", "iWWWWK", "iWWWWW", ".iiWWW"]),
    crystals=["......A..........", ".....AWA.........", ".....AWS.....A...", "..A..AWS....AWA..", ".AWA.AWS....AWS..", ".AWSAAWSS..AAWS..", ".AWSAWWSS.AWAWS..",
              "AWWSAWWSSAWWSWSS.", "AWWSAWWSSAWWSWSS.", "AWWSAWWSSAWWSWSSS", "iiiiiiiiiiiiiiiii"],
    # NIGHT CROSSING
    lamp=mirror(["..YY", ".YWW", "YWWW", "YWWW", ".YWW", "..KK"] + ["...K"] * 13 + ["..KK", ".KKK"]),
    barrier=["KKKKKKKKKKKKKKKKKKKK", "KWWWRRRWWWRRRWWWRRRK", "KWWRRRWWWRRRWWWRRRWK", "KWRRRWWWRRRWWWRRRWWK", "KKKKKKKKKKKKKKKKKKKK", "..KK............KK..", ".KKKK..........KKKK."],
    beacon=mirror(["...P", "..PW", "...P", "...K", "...K", "..KA", "..AK", ".KKA", ".KAK", ".AKK", "KKKA", "KKAK", "KAKK", "KKKK"]),
    # THE FURNACE
    rocks=["....VVVVV.......", "...VOOOOiVV.....", "...VSOOiiVV.....", "....VOOiVV......", ".....VViV.......", "...VVOOOiVVV....", "..VSOOOOiiVVV...", "..VSSOOiiiVVV...", "...VVOOiiVVV....",
           "....VOOiiVV.....", "..VVSOOOiiVVVV..", ".VSSOOOOOiiiVVV.", "VSSOOOOOOiiiVVVV", "VVVVVVVVVVVVVVVV"],
    vent=mirror(["....O", "....O", "...OY", "...OY", "..OYY", "..OYW", "..OYW", "...OW", "..KKK", "..KRR", "..KgG", ".KgGG", ".KgGG", "KKKKK"]),
    pipes=["KKKKKKKKKKKKKKKKKKKK", "KGGGGGGKKGGGGGGKKGGK", "KWWWWWWKKWWWWWWKKWWK", "KGGGGGGKKGGGGGGKKGGK", "KggggggKKggggggKKggK", "KKKKKKKKKKKKKKKKKKKK", "...KgK........KgK...", "...KgK........KgK...", "..KKKKK......KKKKK.."],
    # THE LONG THAW
    slab=["...........VVV....", ".........VVSSAV...", ".......VVSSSAATV..", ".....VVSSSSAAATV..", "...VVSSSSSAAAATTV.", "..VSSSSSSAAAAATTV.", ".VSSSSSSAAAAATTTV.", "VWWWSSSAAAAATTTTTV", ".VWWWWAAAAATTTTTTV",
          "..VVWWWAAATTTTTTTV", "....VVVVVVVVVVVVVV"],
    fin=["..KKKK............", "..KGWGK...........", "...KGWGK..........", "...KGWWGK.........", "....KGWWGK........", "....KRRRRRK.......", ".....KRRRRRK......", ".....KGGWWGGK.....", "......KGGWWGGKK...", "......KgGGGGGGgKK.", ".....KKggggggggggK",
         "KKKKKKKKKKKKKKKKKK"],
    post=mirror(["..KK", ".KRR", ".KRR", ".KWW", ".KWW", ".KRR", ".KRR", ".KWW", ".KWW", ".KRR", ".KRR", ".KKK"]),
)
FIRST = "box", "mine", "lit", "shot", "arrows", "arrows", "flag"       # the same on all tracks; then come those of the track. things.asm knows these numbers
THEMES = {"LAGOON LOOP": (("crystals", LAND), ("snowman", LAND), ("buoy", WATER)), "NIGHT CROSSING": (("lamp", LAND), ("beacon", LAND), ("barrier", LAND)),
          "THE FURNACE": (("rocks", LAND), ("vent", LAND), ("pipes", LAND)), "THE LONG THAW": (("slab", LAND), ("fin", LAND), ("post", LAND))}
FAR_FROM_ROAD = 12              # texels, from the kerb to the middle of a thing


def packed(rows):
    """-> bytes: how many columns, how many rows, for each column where its runs begin (from the first byte on), the runs"""
    n = len(rows[0])
    assert all(len(r) == n for r in rows) and n <= CELLS and len(rows) <= CELLS, rows
    runs, at = [], {}
    offsets = []
    for x in range(n):
        column = "".join(r[x] for r in rows[::-1]).rstrip(".")
        out = []
        while column:
            k = 1
            while k < len(column) and k < 15 and column[k] == column[0]:
                k += 1
            out.append(k * 16 + LETTERS.index(column[0]))
            column = column[k:]
        out = tuple(out + [0])
        if out not in at:
            at[out] = len(runs)
            runs += out
        offsets.append(at[out] + 2 + n)
    assert 2 + n + len(runs) < 256
    return [n, len(rows)] + offsets + runs


def places(t, way, field):
    """-> for each kind from the arrows on a list of places in tiles"""
    rnd, half, taken = random.Random(t["name"]), t["half"], []
    n = len(way)
    ends = [0]
    for i in range(n):
        ends.append(ends[-1] + math.dist(way[i], way[(i + 1) % n]) * 16)
    whole = ends[-1]
    along = lambda s: next(i for i in range(n) if ends[i + 1] > s % whole)

    def direction(i, step=3):
        (ax, ay), (bx, by) = way[(i - step) % n], way[(i + step) % n]
        size = math.dist((ax, ay), (bx, by))
        return (bx - ax) / size, (by - ay) / size

    def try_at(i, side, off, water=LAND, apart=1.6):
        """beside the point i of the way, side = 1 to the right; so far (in tiles) from the middle"""
        dx, dy = direction(i)
        x, y = way[i][0] - dy * side * off, way[i][1] + dx * side * off
        road, sea, _ = field(x, y)
        good = road > FAR_FROM_ROAD - 1 and (sea > 8 if water else sea < -5) and .8 < x < 63 and .8 < y < 63
        good = good and all(math.dist((x, y), q[:2]) > q[2] for q in t.get("clear", ()))
        if good and all(math.dist((x, y), q) > apart for q in taken):
            taken.append((x, y))
            return [(x, y)]
        return []

    kinds = {k: [] for k in ("right", "left", "flag")}
    # the line: a flag on each side
    line = min(range(n), key=lambda i: math.dist(way[i], (t["line"][0], t["line"][1] + .5)))
    for side in 1, -1:
        kinds["flag"] += try_at(line, side, half + 1)
    # boards outside of each sharp bend, where one would drive on straight
    turn = []
    for s in range(0, int(whole), 8):
        a, b = direction(along(s)), direction(along(s + 48))
        turn.append(math.atan2(a[0] * b[1] - a[1] * b[0], a[0] * b[0] + a[1] * b[1]))       # over 48 texels; to the right: positive
    k, m = 0, len(turn)
    start = next(i for i in range(m) if abs(turn[i]) < .2)
    while k < m:
        i = (start + k) % m
        if abs(turn[i]) < 48 / 125:
            k += 1
            continue
        size = 0
        sign = 1 if turn[i] > 0 else -1
        while k + size < m and turn[(i + size) % m] * sign > 48 / 125:
            size += 1
        total = sum(abs(turn[(i + q) % m]) for q in range(size)) * 8 / 48
        if total > .7:
            s = i * 8 + 24
            for q in range(3 if total > 1.2 and t["half"] > 2.6 else 2):
                for off in 1, 1.3, 1.6, .8:
                    got = try_at(along(s + 30 + 26 * q), -sign, half + off, LAND, 1.2)
                    if got:
                        kinds["right" if sign > 0 else "left"] += got
                        break
        k += size
    # and the rest: the things of the track, all along the road
    theme = THEMES[t["name"]]
    room = MOST - sum(map(len, kinds.values()))
    for name, _ in theme:
        kinds[name] = []
    count, step = 0, whole / room
    for turnover in range(6):
        for q in range(room):
            if count == room:
                break
            i, side = along(step * (q + rnd.random() * .8)), rnd.choice((1, -1))
            name, water = theme[(q + turnover) % len(theme)]
            got = try_at(i, side, half + rnd.uniform(.9, 2.6 if water else 2), water, 2.2)
            kinds[name] += got
            count += len(got)
    return kinds


def data(t, kinds, boxes, address):
    """What the program loads for a track, to "address": x of the boxes, the mines and all places, y of the same, where each kind ends, how many things there are, addresses of the pictures, the pictures"""
    names = list(FIRST) + [n for n, _ in THEMES[t["name"]]]
    lists = [kinds[k] for k in ["right", "left", "flag"] + names[len(FIRST):]]
    flat = sum(lists, [])
    assert len(flat) <= MOST
    assert len(boxes) == BOXES
    out = [[round(p[c] * 4) for p in boxes] + [0] * (OBJECTS - BOXES) + [int(p[c] * 4) for p in flat] + [0] * (MOST - len(flat)) for c in (0, 1)]
    ends = [sum(map(len, lists[:i + 1])) for i in range(len(lists))]
    start = address + 2 * (OBJECTS + MOST) + len(lists) + 1 + 2 * len(names)
    where, pictures, at = [], [], {}
    for n in names:
        if n not in at:
            at[n] = start + len(pictures)
            pictures += packed(PICTURES[n])
        where.append(at[n])
    return out[0] + out[1] + ends + [ACTORS + OBJECTS + len(flat)] + [a & 255 for a in where] + [a >> 8 for a in where] + pictures


if __name__ == "__main__":
    import sys
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import gen
    import tracks
    for i, t in enumerate(tracks.TRACKS):
        kinds = gen.scenery_of(t)
        print(t["name"], {k: len(v) for k, v in kinds.items()}, len(data(t, kinds, gen.track(t)["boxes"], 0)), "bytes")
        gen.picture(i, gen.track(t), kinds)
    old = gen.PALETTE[:]
    sheet = []
    for t in tracks.TRACKS:
        gen.PALETTE[:] = old
        for k, c in t["colours"].items():
            gen.PALETTE[k] = c
        names = list(FIRST[:5]) + ["flag"] + [n for n, _ in THEMES[t["name"]]]
        rows = [[gen.PALETTE[13]] * (26 * len(names)) for _ in range(27)]
        for k, name in enumerate(names):
            p = PICTURES[name]
            for y, r in enumerate(p):
                for x, c in enumerate(r):
                    if c != ".":
                        rows[25 - len(p) + y][26 * k + 1 + x] = gen.PALETTE[LETTERS.index(c)]
        sheet += rows
    gen.PALETTE[:] = old
    gen.save_rgb("look_scenery.png", sheet, 4)
