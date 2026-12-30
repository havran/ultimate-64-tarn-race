"""python3 spin/data.py: what the race on the map that turns needs, into build/spin. track(i) and title_parts() are called by build.py. The map and its tables are those of turn/gen_ram.py, the way,
the places at the start and the boxes those of the race seen from above (tools/gen.py)"""
import importlib.util
import math
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "turn"))
import gen_ram as g                     # (it takes "gen" and "tracks" of ../tools)

OUT = os.path.join(ROOT, "build", "spin")
sys.path.insert(0, os.path.join(ROOT, "tools"))      # from here on "title" and so on are those there
for name in [k for k, m in sys.modules.items() if k != "tracks" and os.path.dirname(os.path.abspath(getattr(m, "__file__", None) or "/")) == os.path.join(os.path.dirname(ROOT), "tools")]:
    del sys.modules[name]               # gen_ram keeps the ones it has
above = importlib.util.module_from_spec(importlib.util.spec_from_file_location("gen_above", os.path.join(ROOT, "tools", "gen.py")))
above.__spec__.loader.exec_module(above)
import ground
above.BEHIND = 30, 26, 9, 5, 16, 12, 23, 19    # the places at the start: farther apart, because this picture is lower

BOX, MINE, EDGES = 34, 35, 36           # two characters more than there
BOX_ART = "WWWW WRRW WRRW WWRW WWRW WWWW WWRW WWWW"
MINE_ART = "GBBG BBBB BRRB BRRB BRRB BRRB BBBB GBBG"
MAP_FROM, MAP_TO = 0x83, 0xff           # pages for the map: one piece, under the I/O too
SMALL = g.SMALL
KINDS = above.KINDS
g.EDGES, g.SEGMENTS, g.OUT, g.SMALL_AT = EDGES, [(MAP_FROM, MAP_TO)], OUT, len(above.ORDER)
first_world = g.world
g.ANGLES = 256
g.UNIT, g.SHIFT, g.MIDDLE, g.BIAS, g.PAGES = 1.5, 0, 7, 7, 27      # the sum of three numbers is the page: 4 cycles less for each edge than in turn/, 10 % more wrong points in it
g.near = g.near_table()
KIND = {**{c: "WATER" for c in range(g.ROAD)}, g.ROAD: "ROAD", g.DOTS: "ROAD", g.SNOW: "SNOW", g.SPECKS: "SNOW", g.LINE: "ROAD", g.PAD: "PAD", g.RAMP: "RAMP", BOX: "BOX", MINE: "MINE"}


def write(name, data):
    with open(os.path.join(OUT, name), "wb") as f:
        f.write(bytes(data))


def characters():
    """As in gen_ram.py, with the boxes and the mines"""
    chars, table = g.characters()
    for c, art in (BOX, BOX_ART), (MINE, MINE_ART):
        chars[c] = tuple({"W": 1, "B": 2, "R": 3, "G": 0}[p] for r in art.split() for p in r)
    return chars, table


def world(i):
    """The map of a track without the boxes, and the corners of them"""
    what, far = first_world(g.tracks.TRACKS[i])
    return what, far, ground.track(i)["boxes"]


def track(i):
    """-> [(name of the place in the program or an address, bytes)]"""
    values = above.values(i)[2]
    what, far, boxes = world(i)
    under = [what[y + q // 2][x + q % 2] for x, y in boxes for q in range(4)]
    for x, y in boxes:
        for q in range(4):
            what[y + q // 2][x + q % 2] = BOX
    g.world = lambda t: (what, far)     # track() there makes the pages of it
    t = g.track(i)
    tables = []
    for name, size in ("way_x", 48), ("way_y", 48), ("spot_x", 9), ("spot_y", 9), ("box_under", 36), ("start_x", 8), ("start_y", 8), ("way_n", 1), ("ahead_n", 1), ("fin_y", 1), ("fin_x2", 1):
        v = under if name == "box_under" else values[name][:size]
        tables += v + [0] * (size - len(v))
    out = [("small_map", t["small"]), ("page_of", t["track_data"][6:]), ("way_x", bytes(tables))]
    for at, data in t["segments"]:
        cuts = [at] + [c for c in range(0, 0x10000, 4096) if at < c < at + len(data)] + [at + len(data)]
        out += [(a, data[a - at:b - at]) for a, b in zip(cuts, cuts[1:])]
    return sorted(out, key=lambda b: b[0] == 0xc000)       # that is where the blocks are unpacked: the last one stays there


def title_parts():
    import title
    return title.parts()


def main():
    os.makedirs(OUT, exist_ok=True)
    chars, table = characters()
    write("chars.bin", [sum(c[y * 4 + x] << 6 - 2 * x for x in range(4)) for c in chars for y in range(8)])
    pages = bytearray(256 * (g.PAGES + 1))
    for p in range(g.PAGES):
        for kind in (0, 1):
            for e in range(63):
                pages[p * 256 + 128 + 64 * kind + e] = table[p][kind][e % 32]
    for k in range(g.SEVENTHS ** 2):    # they lie in the lower halves, and are read with "what" (128 to 255) as the index
        for kind in (0, 1):
            for d in range(32):
                pages[(k >> 1) * 256 + (k & 1) * 32 + kind * 64 + d] = g.near[k][d]
    # half a wave is enough for all angles: the sine without its sign (view.asm: turned)
    half = [g.steps(a) for a in range(128)]
    waves = [("of_256", [-t["su"] & 255 for t in half]), ("of_427", [t["tv"] & 255 for t in half]), ("of_hi", [(-t["su"] >> 8) + 2 * (t["tv"] >> 8) for t in half]),
             ("of_127", [t["sin"] for t in half]), ("of_76", [t["lsin"] for t in half]), ("of_off", [abs(g.place(t["su"], g.COLUMN)[0]) for t in half])]
    table = dict(waves)
    for a in range(256):                # is it really so?
        t, s, c = g.steps(a), a & 127, a + 64 & 127
        sine, cosine = (-1 if a & 128 else 1), (-1 if a + 64 & 128 else 1)
        wide = lambda name, k: table[name][k] + 256 * (table["of_hi"][k] & 1 if name == "of_256" else table["of_hi"][k] >> 1)
        assert (t["su"], t["sv"], t["tu"], t["tv"]) == (-sine * wide("of_256", s), cosine * wide("of_256", c), cosine * wide("of_427", c), sine * wide("of_427", s))
        assert (t["cos"], t["sin"], t["lcos"], t["lsin"]) == (cosine * table["of_127"][c], sine * table["of_127"][s], cosine * table["of_76"][c], sine * table["of_76"][s])
        assert [abs(g.place(t[k], g.COLUMN)[0]) for k in ("su", "sv")] == [table["of_off"][s], table["of_off"][c]]
    holes = [p * 256 for p in range(g.SEVENTHS ** 2 + 1 >> 1, g.PAGES)]     # lower halves that are free
    in_tables = {name: at for (name, _), at in zip(waves, holes)}
    for (_, values), at in zip(waves, holes):
        pages[at:at + 128] = bytes(values)
    write("tables.bin", pages[:256 * g.PAGES])
    squares = lambda f: [f(i) ** 2 // 4 for i in range(512)]
    plus, minus = squares(lambda i: i), squares(lambda i: i - 255)
    write("squares.bin", [v & 255 for v in plus] + [v >> 8 for v in plus] + [v & 255 for v in minus] + [v >> 8 for v in minus])
    byte = lambda k, v: "%s .byte %s\n" % (k, ",".join(str(b & 255) for b in v))
    with open(os.path.join(OUT, "angles.inc"), "w") as f:
        f.write("; made by spin/data.py\n")
        for name, values in waves:
            f.write("%s = TABLES + $%04x\n" % (name, in_tables[name]) if name in in_tables else byte(name, values))
    with open(os.path.join(OUT, "classes.inc"), "w") as f:
        f.write("; made by spin/data.py\n")
        f.write(byte("other_hi", [g.FIRST + (48 - k >> 1) - 1 for k in range(49)]))     # of the class on the other side; its low byte is the same
        f.write(byte("near_lo", [(k & 1) * 32 + 128 for k in range(49)]) + byte("near_hi", [g.FIRST + (k >> 1) - 1 for k in range(49)]))
    with open(os.path.join(OUT, "consts.inc"), "w") as f:
        f.write("; made by spin/data.py\nTABLES = $%04x\nTABLES_END = $%04x\nROAD_TO = %d\nSNOW_TO = %d\nMAP_AT = $%04x\nSMALL = %d\nSMALL_AT = %d\n" % (
            g.FIRST * 256, g.FIRST * 256 + 256 * g.PAGES, g.MIDDLE + g.BIAS + 2, g.MIDDLE + g.BIAS, MAP_FROM * 256, SMALL, g.SMALL_AT))
        f.write("".join("K_%s = %d\n" % (a, v) for v, a in enumerate(KINDS)) + "KINDS_OF = [%s]\n" % ", ".join("K_" + KIND[c] for c in range(EDGES)))
        f.write("".join("B_%s = %d\n" % (a.upper(), v) for a, v in above.crafts.BLOCKS.items()) + "C_BOX = %d\nC_MINE = %d\n" % (BOX, MINE))
        f.write("LOAD_PROGRAM = 0\nLOAD_MENU = 1\nLOAD_PICTURE = 2\nLOAD_TRACK = 3\n")


if __name__ == "__main__":
    main()
