"""python3 turn/gen.py: what the C64 needs of the map that turns, from build/rails (python3 rails/scene.py), into build/turn: reu.bin (the picture of the REU), tables.inc, *.bin"""
import json
import math
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM, OUT = os.path.join(ROOT, "build", "rails"), os.path.join(ROOT, "build", "turn")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import crafts
import font

ANGLES = 64                     # 128 are in plain.bin
TILT = .6
WAY_AT, MAPS_AT = 0x10000, 0x11000      # in the REU: 0 the ground, 256 x 256 places of 4 texels; how far along the way, 64 x 64; the maps
ORDER = font.ORDER + ":./!-#_"
MORE = {":": "00000 00100 00100 00000 00100 00100 00000", ".": "00000 00000 00000 00000 00000 01100 01100", "/": "00001 00001 00010 00100 01000 10000 10000",
        "!": "00100 00100 00100 00100 00100 00000 00100", "-": "00000 00000 00000 11111 00000 00000 00000", "#": "11110 11110 11110 11110 11110 11110 11110", "_": "00000 00000 00000 00000 00000 00000 00000"}
SMALL = 7                       # the small map: characters across and down


def write(name, data):
    with open(os.path.join(OUT, name), "wb") as f:
        f.write(bytes(data))


def main():
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(FROM, "track.json")) as f:
        t = json.load(f)
    with open(os.path.join(FROM, "plain.bin"), "rb") as f:
        plain = f.read()
    with open(os.path.join(FROM, "ground.raw"), "rb") as f:
        ground = bytearray(f.read())            # 0 road, 1 snow, 6 water
    for x, y, kind in t["pads"]:                # 2 a pad, 3 a ramp
        for j in range(4):
            for i in range(4):
                if ground[(y * 4 + j) * 256 + x * 4 + i] == 0:
                    ground[(y * 4 + j) * 256 + x * 4 + i] = kind + 1
    n = t["n"]
    way = bytes(min(range(0, n, 3), key=lambda i: (t["x"][i] - x * 16 - 8) ** 2 + (t["y"][i] - y * 16 - 8) ** 2) * 256 // n for y in range(64) for x in range(64))
    reu = bytearray(ground) + way
    assert len(reu) == MAPS_AT
    names = ("at_lo", "at_mid", "at_hi", "wide", "most_x_lo", "most_x_hi", "most_y_lo", "most_y_hi", "mid_x_lo", "mid_x_hi", "mid_y_lo", "mid_y_hi",
             "cos_lo", "cos_hi", "sin_lo", "sin_hi", "low_cos_lo", "low_cos_hi", "low_sin_lo", "low_sin_hi", "signs")
    table = {k: [] for k in names}
    blocks = [(i, 0x4000) for i in range(0, 0x10000, 0x4000)] + [(WAY_AT, 4096)]
    at, every = 2048, len(t["plain"]) // ANGLES
    for a, (w, h, x, y) in enumerate(t["plain"]):
        across, down = w // 4, h // 8
        cells = plain[at:at + across * down]
        at += across * down
        if a % every:
            continue
        if len(reu) >> 19 != len(reu) + len(cells) - 1 >> 19:       # nothing goes over a border of 512 KB: not every REU counts on there
            reu += bytes(-len(reu) % (1 << 19))
        w = 2 * math.pi * a / len(t["plain"])
        part = lambda v: min(65535, round(abs(v) * 65536))
        for k, v in dict(at=(len(reu), 3), most_x=(across * 8 - 313, 2), most_y=(down * 8 - 128, 2), mid_x=(x, 2), mid_y=(y, 2), cos=(part(math.cos(w)), 2), sin=(part(math.sin(w)), 2),
                         low_cos=(part(TILT * math.cos(w)), 2), low_sin=(part(TILT * math.sin(w)), 2)).items():
            for (name, by) in zip(("_lo", "_mid", "_hi") if v[1] == 3 else ("_lo", "_hi"), v[0].to_bytes(v[1], "little")):
                table[k + name].append(by)
        table["wide"].append(across)
        table["signs"].append((128 if math.cos(w) < -1e-9 else 0) | (64 if math.sin(w) < -1e-9 else 0))
        reu += cells
        blocks.append((len(reu) - len(cells), len(cells)))
    write("reu.bin", reu)
    with open(os.path.join(OUT, "blocks.json"), "w") as f:
        json.dump(blocks, f)
    write("chars.bin", plain[:2048])
    write("sprites.bin", crafts.blocks())
    glyphs = dict(font.GLYPHS, **MORE)
    letters = [b for c in ORDER for b in [int(r, 2) << 3 for r in glyphs[c].split()] + [0]]
    side = SMALL * 8                            # the small map: a point is 1024 / side texels
    points = [[sum(ground[int((y + v / 4) * 256 / side) * 256 + int((x + u / 4) * 256 / side)] in (0, 2, 3) for u in range(4) for v in range(4)) > 7 for x in range(side)] for y in range(side)]
    small = [sum(points[r * 8 + j][c * 8 + i] << 7 - i for i in range(8)) for r in range(SMALL) for c in range(SMALL) for j in range(8)]
    write("letters.bin", letters + small)
    squares = lambda f: [f(i) ** 2 // 4 for i in range(512)]
    plus, minus = squares(lambda i: i), squares(lambda i: i - 255)
    write("squares.bin", [v & 255 for v in plus] + [v >> 8 for v in plus] + [v & 255 for v in minus] + [v >> 8 for v in minus])
    write("sine.bin", [round(127 * math.sin(2 * math.pi * i / 256)) & 255 for i in range(320)])
    fixed = lambda v: round((v - 512) * 32) & 0xffff
    i = n - round(70 / t["step"])
    with open(os.path.join(OUT, "tables.inc"), "w") as f:
        f.write("; made by turn/gen.py\nANGLES = %d\nSMALL = %d\nSMALL_AT = %d\nSTART_X = %d\nSTART_Y = %d\nSTART_YAW = %d\n" % (ANGLES, SMALL, len(ORDER), fixed(t["x"][i]), fixed(t["y"][i]), round(t["look"][i] / 2 / math.pi * 65536) & 0xffff))
        f.write('    .enc "turn"\n' + "".join('    .cdef "%s%s", %d\n' % (c, c, k) for k, c in enumerate(ORDER)))
    with open(os.path.join(OUT, "angles.inc"), "w") as f:
        f.write("".join("%s .byte %s\n" % (k, ",".join(map(str, v))) for k, v in table.items()))
    print("REU: %d bytes, %d angles" % (len(reu), ANGLES))


main()
