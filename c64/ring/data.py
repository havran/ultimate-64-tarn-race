"""python3 ring/data.py: what the 3D race for a plain C64 needs, into build/ring. track(i), title_parts() and images(i) are called by build.py"""
import importlib.util
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "build", "ring")
sys.path.insert(0, HERE)
import rings_in
import images as pictures               # it loads the modules of ../../tools and takes their names away again

sys.path.insert(0, os.path.join(ROOT, "tools"))
above = pictures.importlib.util.module_from_spec(importlib.util.spec_from_file_location("gen_above", os.path.join(ROOT, "tools", "gen.py")))
above.__spec__.loader.exec_module(above)
big = pictures.big
ACTORS, BOXES, MINES, MOST = 10, 9, 4, 48
KINDS = above.KINDS
IN_LIST, NEAR_BOX, NEAR_THING = 8, 420, 330             # texels: from there on a thing is in the list of a point of the way
LINES = 112
PLACES = 0xc400, 0xc578, 0xcd40         # of the tables of a track
# sky above and below, mountains (0 to 7, from the colour RAM), road, snow, sea, kerbs far away; the numbers of the C64
LOOKS = [dict(high=14, low=14, mountain=4, road=11, snow=15, sea=3, kerb=10), dict(high=0, low=6, mountain=4, road=11, snow=14, sea=6, kerb=10),
         dict(high=2, low=8, mountain=4, road=11, snow=8, sea=6, kerb=10), dict(high=4, low=14, mountain=6, road=11, snow=10, sea=6, kerb=10)]
MIDDLE = 153                            # quarters of a degree from the first column of the picture to its middle


def write(name, data):
    with open(os.path.join(OUT, name), "wb") as f:
        f.write(bytes(data))


def track(i):
    """-> {name of a table: values}: the way, the boxes, what stands beside the road, what is near each point of the way"""
    t = big.tracks.TRACKS[i]
    values = above.values(i)[2]
    k = big.track(t)
    kinds = big.scenery_of(t)
    names = pictures.sheet(i)["kinds"]
    n = t["points"]
    way = [(p[0] * 16, p[1] * 16) for p in k["points"]]
    things = [(x * 16, y * 16, names[{"right": "arrows", "left": "left"}.get(kind, kind)]) for kind, v in kinds.items() for x, y in v]
    boxes = [(x * 16, y * 16) for x, y in k["boxes"]]
    assert len(things) <= MOST and len(boxes) == BOXES and n <= 48
    lists = []
    for a in range(48):
        near = []
        if a < n:
            # we are between this point and the one before it, or a little farther
            (ax, ay), (bx, by) = way[a - 2], way[a]
            here = way[a - 1]
            size = math.dist((ax, ay), (bx, by))
            dx, dy = (bx - ax) / size, (by - ay) / size
            for q, (x, y) in enumerate(boxes + [p[:2] for p in things]):
                ahead, d = (x - here[0]) * dx + (y - here[1]) * dy, math.dist((x, y), here)
                if ahead > -70 and d < (NEAR_BOX if q < BOXES else NEAR_THING):
                    near.append((d if q >= BOXES else d * .5, q))
        near = [q for _, q in sorted(near)[:IN_LIST]]
        lists += near + [255] * (IN_LIST - len(near))
    # at which points of the way can one be on a box: the first one of the row
    ends = [0]
    for a in range(n):
        ends.append(ends[-1] + math.dist(way[a], way[(a + 1) % n]))
    row = [255] * 48
    for b in range(0, BOXES, 3):
        c = boxes[b + 1]
        a = min(range(n), key=lambda q: math.dist(way[q], c))
        for q in range(-1, 4):
            if 1:
                row[(a + q) % n] = b
    pad = lambda v, size: [int(x) for x in v] + [0] * (size - len(v))
    q = lambda v: [round(x / 4) for x in v]
    first = dict(way_x=pad(values["way_x"], 48), way_y=pad(values["way_y"], 48), t_row=row, start_x=values["start_x"], start_y=values["start_y"], spot_x=q([p[0] for p in boxes]), spot_y=q([p[1] for p in boxes]),
                 way_n=values["way_n"], ahead_n=values["ahead_n"], fin_y=values["fin_y"], fin_x2=values["fin_x2"], **{"t_" + a: [v] for a, v in LOOKS[i].items()})
    second = dict(t_near=lists, t_scene_x=pad(q([p[0] for p in things]), MOST), t_scene_y=pad(q([p[1] for p in things]), MOST), t_scene_k=pad([p[2] for p in things], MOST))
    s = pictures.sheet(i)
    third = dict(t_first=s["first"], t_base=[b & 255 for b in s["base"]], t_tints=s["colours"])
    return first, second, third


def title_parts():
    import title
    return title.parts()


def tables():
    byte = lambda v: [int(x) & 255 for x in v]
    r = lambda x: math.floor(x + .5)
    t = []
    def tb(name, v, page=False):
        v = byte(v)
        t.append(("    .align 256\n" if page else "") + name + "\n" + "".join("    .byte " + ",".join(map(str, v[i:i + 32])) + "\n" for i in range(0, len(v), 32)))
    tb("angle_of", [r(math.atan(2 ** (-d / 128)) * 720 / math.pi) for d in range(1024)], True)
    base = 128 * math.log2(pictures.NEAREST * 64)
    dist = [2 ** ((round(base) + 2 * i + 1) / 128) / 64 for i in range(256)]
    tb("line_of", [min(200, r(big.EYE * big.FOCUS / d)) for d in dist], True)
    v = [(a * 1440 + 1080 * 256) % (1440 * 256) for a in range(256)]
    tb("quart_f", v, True)
    tb("quart_l", [x >> 8 for x in v], True)
    tb("quart_h", [x >> 16 for x in v], True)
    v = [a * 1440 // 256 for a in range(256)]
    tb("part_f", v, True)
    tb("part_l", [x >> 8 for x in v], True)
    tb("turn_by", [r((i - 64) * 32 * 1440 / 65536 / 3 * 2 * f) for f in (1, 5 / 6) for i in range(128)], True)         # view.asm: PAL, NTSC (50 steps in 60 frames)
    tb("nudge", [max(-2, min(2, int(e / 4))) for e in range(-16, 16)])
    v = [r((i if i < 32 else i - 64) * 65536 / 1440) for i in range(64)]
    tb("ahead_l", v)
    tb("ahead_h", [x >> 8 for x in v])
    s = [r(1280 * math.sin(a * math.pi / 128)) for a in range(322)]
    tb("back_l", s)
    tb("back_h", [x >> 8 for x in s])
    tb("log_of", [min(127, r(128 * math.log2(a / 128))) for a in range(128, 256)])
    tb("log_sec", [r(-128 * math.log2(math.cos(a * math.pi / 720))) + -round(base) % 256 for a in range(182)])        # and what is missing to NEAREST_LOG
    tb("low_of", [(y & 1) << 7 for y in range(16)])
    tb("high_of", [y >> 1 for y in range(16)])
    # eighths of the world, seen from "look" (0 = north), 11.25 degrees of it at a time: bit 0 to 3 the longer distance is that to the east or west: east and south, west and south, east and north, west and north; 4 to 7: the other one is
    q = []
    for a in range(32):
        middle, m = (a + .5) * 11.25 - 90, 0
        for k, c in enumerate((0, 3, 7, 4, 1, 2, 6, 5)):
            if abs((c * 45 + 22.5 - middle + 180) % 360 - 180) < 22.5 + 5.7 + 188 / 4:
                m |= 1 << k
        q.append(m)
    tb("eighths", q)
    near = lambda d: round((128 * math.log2(d * 64) - round(base)) / 2)
    return "".join(t), dict(NEAREST_LOG=round(base), WIND_FROM=near(56), WIND_TO=near(96))


def main():
    os.makedirs(OUT, exist_ok=True)
    more = rings_in.main(OUT)
    text, numbers = tables()
    with open(os.path.join(OUT, "tables.inc"), "w") as f:
        f.write("; made by ring/data.py\n" + text)
    sheets = [pictures.sheet(i) for i in range(4)]
    names = sheets[0]["names"]
    kinds = sheets[0]["kinds"]
    assert all(s["base"][:16] == sheets[0]["base"][:16] for s in sheets) and sheets[0]["theme"] >= 128       # the bank with the first 128 images is the same for all tracks
    numbers.update(more, LINES=LINES, RIVAL_VIEWS=9, EFFECTS=pictures.EFFECTS, FAR_VIEWS=pictures.FAR_VIEWS, K_IMAGE_BOX=kinds["box"], K_IMAGE_MINE=kinds["mine"], K_IMAGE_SHOT=kinds["shot"], IMAGE_KINDS=len(kinds), OWN_IMAGES=sheets[0]["own"], NUMBER_IMAGES=sheets[0]["digits"],
                   MIDDLE=MIDDLE, EDGE_AT=84, SHORE_AT=184, BLOCKS=95, EARLIEST=130, LATEST=240, IN_TIME=204, HURRY=112, RESTS=15, FRAME_LINE=251, NUMBER_X=36, NUMBER_Y=56,
                   LOAD_PROGRAM=0, LOAD_MENU=1, LOAD_PICTURE=2, LOAD_RACE=3, LOAD_TRACK=4)
    with open(os.path.join(OUT, "consts.inc"), "w") as f:
        f.write("; made by ring/data.py\n" + "".join("%s = %s\n" % x for x in numbers.items()) + "".join("K_%s = %d\n" % (a, v) for v, a in enumerate(KINDS)))
    with open(os.path.join(OUT, "track.inc"), "w") as f:
        for at, part in zip(PLACES, track(0)):
            f.write("    .virtual $%x\n" % at + "".join("%-9s .fill %d\n" % (k, len(v)) for k, v in part.items()) + "    .endv\n")
    return sheets


def matrices(i):
    """$c000 to $cfff at the start of track i: four screens, the tables of the track between them. The program is not here, only what does not change"""
    out = bytearray([255] * 0x1000)
    for at in 0, 0xc00:
        out[at:at + 7 * 40] = [10] * 280
    out[880:1000] = [10] * 120
    for at, part in zip(PLACES, track(i)):
        for v in part.values():
            out[at - 0xc000:at - 0xc000 + len(v)] = bytes(v)
            at += len(v)
    return bytes(out)


if __name__ == "__main__":
    main()
