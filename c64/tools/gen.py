"""python3 tools/gen.py [track]: build/chars.bin, map.bin, kinds.bin, sprites.bin, font.bin, track.inc"""
import os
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
ROAD, SNOW, WATER, PAD, RAMP, MIXED = range(6)
BEHIND = 23, 20, 5, 7, 10, 12, 15, 17          # the line, 4 texels: our place at the start, the last one, and those of the others
MAX_SPOTS = 32


def write(name, data):
    with open(os.path.join(ground.BUILD, name), "wb") as f:
        f.write(bytes(data))


def lines(name, values):
    return "%s\n" % name + "".join("    .byte " + ", ".join("$%02x" % v for v in values[i:i + 16]) + "\n" for i in range(0, len(values), 16))


def main(i=0):
    t, k = tracks.TRACKS[i], ground.track(i)
    chars = k["chars"] + [0] * (256 - len(k["chars"]))
    write("chars.bin", b"".join(ground.bytes_of(c) for c in chars))
    rows = [r[:] for r in k["rows"]]
    under = [rows[y + q // 2][x + q % 2] for x, y in k["boxes"] for q in range(4)]
    for x, y in k["boxes"]:
        for q, n in enumerate(k["box"]):
            rows[y + q // 2][x + q % 2] = n
    write("map.bin", [c for r in rows for c in r])
    pads = {c for n in range(4) for c in ground.turned(ground.PAD_N, n)}
    ramps = {c for n in range(4) for c in ground.turned(ground.RAMP, n)}
    kinds = []
    for c in chars:
        s = {p for r in ground.rows_of(c) for p in r}
        kinds.append(PAD if c in pads else RAMP if c in ramps else ROAD if c in ground.ROADS or c in ground.LINE or c in ground.BOX else SNOW if c in ground.ICES else
                     WATER if c in ground.WATERS or s == {ground.WATER} else SNOW if s == {ground.ICE} else ROAD if s == {ground.ROAD} else MIXED)
    write("kinds.bin", kinds)
    write("sprites.bin", crafts.blocks())
    write("font.bin", font.data() + [b for r in SIGNS.values() for b in [int(v, 2) << 3 for v in r.split()] + [0]])
    n, (x, row) = t["points"], t["line"]
    road = lambda y: min((p for p in tracks.curve(t) if abs(p[0] - x) < 4), key=lambda p: abs(p[1] - y))[0]
    side = 6 if t["half"] > 3 else 5
    spots = [(x, y, 7) for x, y in k["boxes"]]
    for (x_, y_), c in sorted(k["spots"].items()):
        if x_ % 2 == 0 and y_ % 2 == 0:
            spots.append((x_, y_, c))
    assert len(spots) <= MAX_SPOTS
    look = ground.LOOKS[i]
    with open(os.path.join(ground.BUILD, "track.inc"), "w") as f:
        f.write("WAY_N = %d\nAHEAD_N = %d\nFIN_Y = %d\nFIN_X2 = %d\nSPOTS_N = %d\nBOXES = %d\nC_ROAD = %d\nC_WATER = %d\nC_ICE = %d\nC_KERB = %d\nBOX_CHAR = [%s]\n"
                % (n, t["ahead"], row * 4 + 2, (x + 8) * 4, len(spots), len(k["boxes"]), *look, ", ".join(map(str, k["box"]))))
        f.write("".join("B_%s = %d\n" % (a.upper(), v) for a, v in crafts.BLOCKS.items()))
        f.write("".join("K_%s = %d\n" % (a, v) for a, v in zip(("ROAD", "SNOW", "WATER", "PAD", "RAMP", "MIXED"), range(6))))
        for name, values in (("way_x", [round(p[0] * 4) for p in k["points"]]), ("way_y", [round(p[1] * 4) for p in k["points"]]),
                             ("start_x", [round(road(row + .5 + b / 4) * 4) + s * side for b, s in zip(BEHIND, (1, -1) * 4)]), ("start_y", [row * 4 + 2 + b for b in BEHIND]),
                             ("spot_x", [s[0] for s in spots]), ("spot_y", [s[1] for s in spots]), ("spot_c", [s[2] | 8 for s in spots]), ("box_under", under)):
            f.write(lines(name, values))
    print("%s: kinds %s, %d spots" % (t["name"], [kinds.count(v) for v in range(6)], len(spots)))
    return k


if __name__ == "__main__":
    main(int(sys.argv[1]) - 1 if len(sys.argv) > 1 else 0)
