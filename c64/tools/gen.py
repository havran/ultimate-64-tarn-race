"""python3 tools/gen.py: build/sprites.bin, font.bin, track.inc, and for each track, packed (tools/pack.rs): track_N.pck (characters, tables), map_N.pck, card_N.pck (the small map)"""
import collections
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import crafts
import font
import ground
import tracks

SIGNS = {":": "00000 00100 00100 00000 00100 00100 00000", ".": "00000 00000 00000 00000 00000 01100 01100", "/": "00001 00001 00010 00100 01000 10000 10000",
         "!": "00100 00100 00100 00100 00100 00000 00100", "-": "00000 00000 00000 11110 00000 00000 00000", "#": "11111 11111 11111 11111 11111 11111 11111",
         "_": "00000 00000 00100 01110 00100 00000 00000"}
ORDER = font.ORDER + "".join(SIGNS)
BEHIND = 23, 20, 5, 7, 10, 12, 15, 17          # the line, 4 texels: our place at the start, the last one, and those of the others
MAX_SPOTS = 32


def write(name, data):
    with open(os.path.join(ground.BUILD, name), "wb") as f:
        f.write(bytes(data))


def packed(name, data):
    """-> the packed bytes, also in build/NAME.pck; kept until the data change"""
    raw, out = os.path.join(ground.BUILD, name + ".raw"), os.path.join(ground.BUILD, name + ".pck")
    data = bytes(data)
    if not (os.path.exists(raw) and os.path.exists(out) and open(raw, "rb").read() == data):
        write(name + ".raw", data)
        subprocess.run([packer(), "data", raw, out], check=True)
    return open(out, "rb").read()


def packer():
    source, out = os.path.join(ground.ROOT, "tools", "pack.rs"), os.path.join(ground.BUILD, "pack")
    if not os.path.exists(out) or os.path.getmtime(out) < os.path.getmtime(source):
        subprocess.run(["rustc", "-O", "-o", out, source], check=True)
    return out


def card(k):
    """A small map for the title: 16 x 16 characters, a point is 2 x 2 characters of the track and two lines high -> 256 numbers, the characters from CARD_CHARS on"""
    counts = [collections.Counter(p for r in ground.rows_of(c) for p in r) for c in k["chars"]]
    rows, line = k["rows"], k["chars"].index(ground.LINE[0])
    p = [[0] * 64 for _ in range(64)]
    for y in range(64):
        for x in range(64):
            four = [rows[2 * y + v][2 * x + u] for u in range(2) for v in range(2)]
            c = sum((counts[n] for n in four), collections.Counter())
            c[ground.KERB] = 0
            c[ground.ROAD] *= 2         # or the narrow ones have holes
            p[y][x] = 3 if line in four else max(range(3), key=lambda n: c[n])
    cells = [bytes(p[4 * y + v // 2][4 * x] << 6 | p[4 * y + v // 2][4 * x + 1] << 4 | p[4 * y + v // 2][4 * x + 2] << 2 | p[4 * y + v // 2][4 * x + 3] for v in range(8))
             for y in range(16) for x in range(16)]
    chars = sorted(set(cells))
    assert CARD_CHARS + len(chars) <= 256
    return bytes(CARD_CHARS + chars.index(c) for c in cells) + b"".join(chars)


CARD_CHARS = 64
TABLES = [("kinds", 256), ("way_x", 48), ("way_y", 48), ("spot_x", MAX_SPOTS), ("spot_y", MAX_SPOTS), ("spot_c", MAX_SPOTS), ("box_under", 36), ("start_x", 8), ("start_y", 8),
          ("way_n", 1), ("ahead_n", 1), ("fin_y", 1), ("fin_x2", 1), ("spots_n", 1), ("c_road", 1), ("c_water", 1), ("c_ice", 1), ("c_kerb", 1)]
KINDS = "ROAD", "SNOW", "WATER", "PAD", "RAMP", "MIXED", "BOX", "MINE"


def track(i):
    t, k = tracks.TRACKS[i], ground.track(i)
    chars = k["chars"] + [0] * (256 - len(k["chars"]))
    rows = [r[:] for r in k["rows"]]
    under = [rows[y + q // 2][x + q % 2] for x, y in k["boxes"] for q in range(4)]
    for x, y in k["boxes"]:
        for q, n in enumerate(ground.BOX):
            rows[y + q // 2][x + q % 2] = ground.FIXED.index(n)
    pads = {c for n in range(4) for c in ground.turned(ground.PAD_N, n)}
    ramps = {c for n in range(4) for c in ground.turned(ground.RAMP, n)}
    kinds = []
    for c in chars:
        s = {p for r in ground.rows_of(c) for p in r}
        kinds.append(KINDS.index("PAD" if c in pads else "RAMP" if c in ramps else "BOX" if c in ground.BOX else "MINE" if c in ground.MINE else
                                 "ROAD" if c in ground.ROADS or c in ground.LINE or s == {ground.ROAD} else "SNOW" if c in ground.ICES or s == {ground.ICE} else
                                 "WATER" if c in ground.WATERS or s == {ground.WATER} else "MIXED"))
    x, row = t["line"]
    road = lambda y: min((p for p in tracks.curve(t) if abs(p[0] - x) < 4), key=lambda p: abs(p[1] - y))[0]
    side = 6 if t["half"] > 3 else 5
    spots = [(x, y, 7) for x, y in k["boxes"]]          # the boxes are the first ones
    for (x_, y_), c in sorted(k["spots"].items()):
        if x_ % 2 == 0 and y_ % 2 == 0:
            spots.append((x_, y_, c))
    assert len(spots) <= MAX_SPOTS and len(k["boxes"]) == 9
    look = ground.LOOKS[i]
    values = dict(kinds=kinds, way_x=[round(p[0] * 4) for p in k["points"]], way_y=[round(p[1] * 4) for p in k["points"]],
                  start_x=[round(road(row + .5 + b / 4) * 4) + s * side for b, s in zip(BEHIND, (1, -1) * 4)], start_y=[row * 4 + 2 + b for b in BEHIND],
                  spot_x=[s[0] for s in spots], spot_y=[s[1] for s in spots], spot_c=[s[2] | 8 for s in spots], box_under=under,
                  way_n=[t["points"]], ahead_n=[t["ahead"]], fin_y=[row * 4 + 2], fin_x2=[(x + 8) * 4], spots_n=[len(spots)],
                  c_road=[look[0]], c_water=[look[1]], c_ice=[look[2]], c_kerb=[look[3] | 8])
    tables = []
    for name, size in TABLES:
        assert len(values[name]) <= size, name
        tables += values[name] + [0] * (size - len(values[name]))
    data = b"".join(ground.bytes_of(c) for c in chars) + bytes(tables)
    parts = [packed("track_%d" % (i + 1), data), packed("map_%d" % (i + 1), [c for r in rows for c in r]), packed("card_%d" % (i + 1), card(k))]
    print("%s: kinds %s, %d spots, packed %s" % (t["name"], [kinds.count(v) for v in range(len(KINDS))], len(spots), [len(p) for p in parts]))
    return parts


def main():
    write("sprites.bin", crafts.blocks())
    write("font.bin", font.data() + [b for r in SIGNS.values() for b in [int(v, 2) << 3 for v in r.split()] + [0]])
    for i in range(len(tracks.TRACKS)):
        track(i)
    with open(os.path.join(ground.BUILD, "track.inc"), "w") as f:
        f.write("; from tools/gen.py: what a track has behind its characters\n    .virtual TABLES\n" + "".join("%-9s .fill %d\n" % x for x in TABLES) + "tables_end\n    .endv\n")
        f.write("".join("B_%s = %d\n" % (a.upper(), v) for a, v in crafts.BLOCKS.items()))
        f.write("".join("K_%s = %d\n" % (a, v) for v, a in enumerate(KINDS)))
        f.write("CARD_CHARS = %d\nC_PLAIN_ROAD = 0\nC_PLAIN_WATER = 5\nC_PLAIN_ICE = 8\nC_BOX = %d\nC_MINE = %d\n" % (CARD_CHARS, ground.FIXED.index(ground.BOX[0]), ground.FIXED.index(ground.MINE[0])))
        f.write("LOOKS = [%s]\n" % ", ".join(str(v) for r in ground.LOOKS for v in r))
        for i, t in enumerate(tracks.TRACKS):
            f.write('name_%d  .text "%s"\n    .fill %d, 10\n' % (i, t["name"], 16 - len(t["name"])))


if __name__ == "__main__":
    main()
