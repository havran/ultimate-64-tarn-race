"""python3 rings.py: the ground of the 3D race for a plain C64, for all four tracks, into out/ (what is in it: rings.inc, ringcode.asm). The same input gives the same bytes.
rings.c has the model; here its tables become memory for the C64, and each ring (a row of the screen) gets its own code in the cartridge: for each group of rays that see the same entry of the map
one look at the map, then a few instructions for each cell. The other parts: ringcode.asm (what runs in the RAM), ringmark.asm (the marks on the ground, in the cartridge), ringirq.asm (the kerb)."""
import math
import os
import struct
import subprocess

import fields

HERE = os.path.dirname(os.path.abspath(__file__))
BUILD, OUT = os.path.join(HERE, "build"), os.path.join(HERE, "out")
TRACKS, RAYS, COLS, ROWS, DIRS, MARKS = 4, 180, 39, 14, 64, 12
SPLIT, WHOLE, GROUPS, TOP, Y0 = 2, 7, 33, 115, 8        # rows with the far map; the first row with all its code in one bank, groups that it can have; the first line of the ground on the screen, below the horizon
MOVED, MOVE_ROW = 4, 0x9ef0            # so many rows are drawn only in each second picture (up to WHOLE when the program is late); where the code is that moves them (mover)
FIRST_MARK_ROW, SIZES = 3, 4
PAINT, COLOUR_CHAINS = 0x9400, 0x8800  # ringpaint.asm in the bank with the mountains
# the memory. In the pages of COSC only the upper halves are used (Y = 128 + direction); the far map lies in the lower ones. $2880, $2980 ... $3680 are free, 128 bytes each
COSC, MAP1, STATE, MARK_LIST, MAP0, SEA, CP, ROWT, DVT, EVENTS, CP1, END = 0x1000, 0x1000, 0x3000, 0x3600, 0x3700, 0x5f00, 0x6000, 0x6200, 0x6800, 0x7800, 0x7a00, 0x7c00
SCREEN = 0xc000 + 40 * 8
# zero page, up to PZ + 65; the code in the banks knows these numbers. RAY0, OWN_X, OWN_Y: copies of k0, camx, camy
ZP = dict(WHAT=0x02, DD=0x03, PT=0x04, CAMC=0x06, wa=0x0a, cu=0x0c, cv=0x0d, mid=0x0e, shift=0x10, shift_2=0x11, more=0x12, part=0x13, part_2=0x14, any=0x15, RAY0=0x16, OWN_X=0x17, OWN_Y=0x19, PZ=0x40)
MARK_ZP = dict(jump=0x30, colr=0x32, row_now=0x34, count=0x35, at_y=0x36, end=0x37, first=0x38, behind=0x39, colour=0x3a, kind=0x0e)      # kind: mid
TEXT = 225                                              # the line of the interrupt before the texts, which begin in line 227
KERB_FROM = 30                                          # lines below the horizon; farther away the stripes of the kerb are only its mean colour (each change is an interrupt)
SWITCH = 180, 186                                       # the lines in which the sprites may be switched


def near(x):
    return math.floor(x + .5)


def new(c):
    """the number of a character on the C64: 128 to 131 are the plain ones again, 4 to 7 and 132 to 137 are free"""
    return c if c < 128 else c + 4 if c < 230 else c + 4


class Tables:
    """what rings.c writes"""
    def __init__(self, data):
        self.d, self.p = data, 0
        self.ring = []
        for _ in range(ROWS):
            q = dict(m=self.raw(1)[0], du=self.signed(RAYS), dv=self.signed(RAYS))
            for name in "kc", "ka", "gc", "ga", "group", "sg":
                q[name] = self.raw(RAYS)
            q["scale"], (q["most"], levels, kinds), q["kind_of"] = self.raw(256), self.raw(3), self.raw(DIRS)
            q["pattern"] = [self.raw(levels) for _ in range(kinds)]
            q["use"] = [struct.unpack("<%di" % levels, self.raw(4 * levels)) for _ in range(kinds)]     # how often each is needed
            self.ring.append(q)
        self.chars = self.raw(2048)
        self.maps = [[[self.raw(n * n) for _ in range(2)] for n in (64, 32)] for _ in range(TRACKS)]
        self.sin, self.cos = self.signed(RAYS), self.signed(RAYS)
        self.log1, self.log2, self.hyp, self.size = self.raw(256), self.raw(256), self.raw(256), self.raw(RAYS)
        self.top, self.end = [self.raw(256) for _ in range(SIZES)], [self.raw(256) for _ in range(SIZES)]
        self.col = [self.raw(256) for _ in range(ROWS)]
        self.marks = []
        for _ in range(TRACKS):
            n, q = self.raw(1)[0], self.raw(16 * 8)
            self.marks.append([struct.unpack_from("<HHBBH", q, i * 8) for i in range(n)])
        self.boxes = [self.signed(4) for _ in range(RAYS)]
        assert self.p == len(data)

    def raw(self, n):
        self.p += n
        return self.d[self.p - n:self.p]

    def signed(self, n):
        return [b - 256 if b > 127 else b for b in self.raw(n)]

    def box(self):
        """for each 9 rays: the first step of 8 texels in x where a mark can be, and how many; for y it is the box of the direction 45 rays before"""
        step, out = 9, []
        for i in range(RAYS // step):
            b = [self.boxes[k][:2] for k in range(i * step, i * step + step)] + [self.boxes[(k + 45) % RAYS][2:] for k in range(i * step, i * step + step)]
            first, last = min(q[0] for q in b), max(q[1] for q in b)
            out.append((first, last - first + 1))
        return out + out[:15]


def listing(v):
    return "\n".join(" .byte " + ",".join(map(str, v[i:i + 32])) for i in range(0, len(v), 32))


def groups_of(q, first=0, last=RAYS):
    out, k = [], first
    while k < last:
        e = k + 1
        while e < last and q["group"][e] == q["group"][k]:
            e += 1
        out.append((k, e))
        k = e
    return out


def code(q, r, first, last):
    """The code of a ring for the rays first to last - 1. X = 215 - k0 (k0: the ray in the first column); a ray is left out, and the row is finished, when X says that it is right of the screen.
    e<ray>: a cell with an edge, q<ray>: a plain one. -> text, where a view that begins with this ray enters (rows with their code in two banks)"""
    m, o, since, small = q["m"], [], 0, r >= WHOLE
    far, groups, row, last_row = 64 if m else 96, groups_of(q, first, last), SCREEN + 40 * r - 215, r == ROWS - 1
    every = 2 if last_row else 4                        # behind the last row are texts; a cell too much in the others does no harm, the next row comes after it
    enter = {}

    def look(a, sg, plain, long=False):
        """the entry of the map, whether it has an edge, how far away that is, and the characters for this direction"""
        at = ZP["PZ"] + 2 * (q["dv"][a] + 16)
        o.append(" ldy #%d\n lda (%d),y" % (16 + q["du"][a], at))
        o.append(" bmi +\n jmp %s\n+" % plain if long else " bpl " + plain)
        o.append(" sta %d\n ldy #%d\n lda (%d),y\n ldy %d\n adc (%d),y\n adc $%04x,y\n tay\n lda SC,y" % (
            ZP["WHAT"], far + q["du"][a], at, ZP["WHAT"], ZP["CAMC"] + 2 * m, COSC + 256 * q["gc"][a] + -q["ga"][a] % 64))
        o.append(" bpl +\n jmp %s\n+" % plain if long else " bmi " + plain)
        o.append(" sta %d\n ldy %d" % (ZP["DD"], ZP["WHAT"]))
        turn(sg)

    def turn(sg):
        o.append(" lda PTLO + %d,y\n sta %d\n lda PTHI + %d,y\n sta %d" % (sg - 128, ZP["PT"], sg - 128, ZP["PT"] + 1))
    for a, b in groups:
        label = "%d_%d" % (a, b)
        o.append("g%d" % a)
        enter[a] = "g%d" % a
        look(a, q["sg"][a], "p" + label, b - a > 6)
        marks = [since, since]
        for way in 0, 1:                                # 0: cells with an edge, 1: plain ones
            if way:
                o.append("x%s rts\np%s" % (label, label))
            n = since
            for k in range(a, b):
                if way:
                    o.append("q%d sta $%04x,x" % (k, row + k))
                else:
                    if k > a:
                        o.append(" ldy %d" % ZP["WHAT"])
                        if q["sg"][k] != q["sg"][k - 1]:
                            turn(q["sg"][k])
                    o.append("e%d lda %d\n adc $%04x,y\n tay\n lda (%d),y\n sta $%04x,x" % (k, ZP["DD"], COSC + 256 * q["kc"][k] + -q["ka"][k] % 64, ZP["PT"], row + k))
                n += 1
                if k == b - 1 and b < last and n > every / 2 or k < b - 1 and n >= every and (last_row or not way):
                    o.append(" cpx #%d\n" % (254 - k - 1) + (" bcs x" + label if way or b - k < 8 else " bcc +\n rts\n+"))
                    n = 0
            marks[way] = n
            if not way:
                o.append(" jmp g%d" % b)
        since = max(marks)
        if small:
            continue
        late = None                                     # a view that begins inside of the group: the look at the map, then to its cell
        for k in range(a + 1, b):
            if q["sg"][k] != late:
                late = q["sg"][k]
                name = "l%d" % k
            enter[k] = name
    o.append("g%d rts" % last)
    for name in sorted(set(enter.values()), key=lambda s: int(s[1:])):
        if name[0] == "l":
            k = int(name[1:])
            o.append(name)
            look(next(a for a, b in groups if a < k < b), q["sg"][k], "v" + name)
            o.append(" jmp to_e\nv%s jmp to_q" % name)
    if not small:
        for name, store, load in ("e", "", "ldy"), ("q", " sta %d\n" % ZP["WHAT"], "lda"):
            o.append("to_%s\n%s ldy %d\n lda %sLO,y\n sta %d\n lda %sHI,y\n sta %d\n %s %d\n jmp (%d)" % (name, store, ZP["RAY0"], name.upper(), ZP["mid"], name.upper(), ZP["mid"] + 1, load, ZP["WHAT"], ZP["mid"]))
    return "\n".join(o), [enter.get(k) for k in range(first, last)]


def assemble(text, name):
    """-> bytes"""
    source, out = os.path.join(BUILD, name + ".asm"), os.path.join(BUILD, name + ".bin")
    with open(source, "w") as f:
        f.write(text)
    subprocess.run(["64tass", "-a", "-q", "-b", source, "-o", out, "-l", os.path.join(BUILD, name + ".lbl")], check=True)
    with open(out, "rb") as f:
        return f.read()


def table(name, values, fill=0):
    """a table of labels or numbers, and so many bytes that are free behind it"""
    return name + "\n" + "\n".join(" .byte " + ",".join(map(str, values[i:i + 16])) for i in range(0, len(values), 16)) + ("\n .fill %d" % fill if fill else "") + "\n"


def mover(r, left):
    """A row that is not drawn in this picture, but moved because we turn: 1 to 4 cells to the left (x: how many; it stands in the bank for rays 0 to 89) or 1 to 3 to the right (x: 4 - so many; the other bank).
    What comes in at the side is the last cell again, until the next picture"""
    row, last = SCREEN + 40 * r, COLS - 1
    if left:                                            # we turn to the left, the cells go to the right
        o = [" ldy $%04x" % row] + [" lda $%04x,x\n sta $%04x" % (row + c - 4, row + c) for c in range(last, 0, -1)]
        o += [" tya\n sta $%04x" % row] + [" cpx #%d\n bcs +\n sta $%04x" % (4 - i, row + i) for i in (1, 2)]
    else:
        o = [" ldy $%04x" % (row + last)] + [" lda $%04x,x\n sta $%04x" % (row + c, row + c) for c in range(last)]
        o += [" tya\n sta $%04x" % (row + last)] + [" cpx #%d\n bcc +\n sta $%04x" % (i + 1, row + last - i) for i in (1, 2, 3)]
    return "\n".join(o) + "\n+ rts\n"


def in_pages(q, at, end):
    """where the characters of each direction go: a read over the edge of a page takes a cycle more, so these edges come where they are needed least -> the places, how many of these cycles there are"""
    n, levels, back = len(q["pattern"]), len(q["pattern"][0]), 24 - q["most"]
    sums = [[0] * (levels + 1) for _ in range(n)]
    for a, use in zip(sums, q["use"]):
        for i in range(levels - 1, -1, -1):
            a[i] = a[i + 1] + use[i]
    cost = lambda k, p: sums[k][min(levels, max(0, 256 - (p - back) % 256 - back))]
    best, slack = (1e9, []), end - at - n * levels
    for turn in range(8):                               # from the front: always the direction that fits best here, with up to "few" bytes left out before it
        few, p, left, out, total, spare = slack * turn // 7, at, set(range(n)), [], 0, slack
        while left:
            c, _, gap, k = min((cost(k, p + g) + g * sum(map(sum, q["use"])) / n / 400, -sums[k][0], g, k) for k in left for g in range(min(few, spare) + 1))
            p, spare, total = p + gap, spare - gap, total + cost(k, p + gap)
            out.append((k, p))
            left.remove(k)
            p += levels
        best = min(best, (total, out))
    return dict(best[1]), best[0]


def ring_banks(t):
    """-> the banks, for each row the numbers of its first and its last one, rays 0 to 89 and 90 to 179"""
    banks, of = [], []
    for r, q in enumerate(t.ring):
        parts, got, free, cycles = 1 if r >= WHOLE else 2, [], [], []
        for first in range(0, RAYS, RAYS // parts):
            last = first + RAYS // parts
            text, enter = code(q, r, first, last)
            to_kind = lambda half, sign: table("PT" + half, ["%s(PATTERN_%d + %d)" % (sign, q["kind_of"][d & 63], q["most"] - 24) for d in range(2 * DIRS - 1)])     # the direction of the edge, seen from the cell -> its characters; twice
            tables = {}                                                             # around, because it is a sum. Both tables begin in the middle of a page, then no read goes over the edge of a page
            for kind in "eq":
                for half, sign in ("LO", "<"), ("HI", ">"):
                    name = kind.upper() + half
                    tables[name] = table(name + ("_" if first else ""), ["%s%s%d" % (sign, kind, k) for k in range(first, last)]) + ("%s = %s_ - %d\n" % (name, name, first) if first else "")
            if parts == 2:                              # ENT: where to enter, from outside with k0
                gaps = tables.pop("ELO"), tables.pop("EHI")
                for half, sign in ("LO", "<"), ("HI", ">"):
                    tables["ENT" + half] = table("ENT" + half, [0] * first + [sign + e for e in enter], RAYS - last)
            else:                                       # ringcode.asm looks at the map for the first group
                g = groups_of(q)
                assert len(g) <= GROUPS
                tables["GROUP"] = table("GROUP", [next(i for i, (a, b) in enumerate(g) if a <= k < b) for k in range(RAYS)])
                gaps = ["".join(table(name, [f(a) for a, b in g], GROUPS - len(g)) for name, f in some) for some in (
                    (("G_AT", lambda a: ZP["PZ"] + 2 * (q["dv"][a] + 16)), ("G_DU", lambda a: q["du"][a] + 16), ("G_LO", lambda a: -q["ga"][a] % 64)), (("G_HI", lambda a: (COSC >> 8) + q["gc"][a]), ("G_SG", lambda a: q["sg"][a] % 64)))]
            o = " * = $8000\n.logical $8000\n" + table("SC", [c - 128 if c > 127 else 128 + c for c in q["scale"]])
            o += gaps[0] + " .fill $8180 - *\n" + to_kind("LO", "<") + gaps[1] + " .fill $8280 - *\n" + to_kind("HI", ">") + "".join(tables.values()) + "START\n" + text + "\n"
            name, end, kinds = "ring_%d_%d" % (r, first), MOVE_ROW if r < WHOLE else 0xa000, range(len(q["pattern"]))
            assemble(o + "PATTERN\n" + "".join("PATTERN_%d = $8100\n" % k for k in kinds) + ".here\n", name)
            at = labels(name)["PATTERN"]
            assert end - at >= len(kinds) * len(q["pattern"][0]), "no room in %s: %d bytes too many (room in rings.c)" % (name, at + len(kinds) * len(q["pattern"][0]) - end)
            free.append(end - at - len(kinds) * len(q["pattern"][0]))
            places, more = in_pages(q, at, end)
            for k in sorted(kinds, key=lambda k: places[k]):
                o += " .fill $%04x - *\nPATTERN_%d\n%s\n" % (places[k], k, listing([new(c) for c in q["pattern"][k]]))
            cycles.append(100 * more // max(1, sum(map(sum, q["use"]))))
            got.append(assemble(o + (" .fill $%04x - *\n" % MOVE_ROW + mover(r, first > 0) if r < WHOLE else "") + " .cerror * > $a000\n.here\n", name))
        print("row", r, "directions", len(kinds), "levels", len(q["pattern"][0]), "free", free, "over the edge of a page", cycles, "%")          # more free than the levels: there is room for one more direction (room in rings.c)
        of.append([len(banks), len(banks) + parts - 1])
        banks += [b.ljust(8192, b"\0") for b in got]
    return banks, of


def labels(name):
    with open(os.path.join(BUILD, name + ".lbl")) as f:
        return {q[0].strip(): int(q[1].strip().replace("$", "0x"), 0) for q in (line.split("=") for line in f) if len(q) == 2 and q[1].strip()[:1] in "$0123456789"}


def memory(t):
    """what all tracks share, COSC to EVENTS; where the maps of a track belong there is sea"""
    ram = bytearray(END - COSC)

    def put(a, b):
        ram[a - COSC:a - COSC + len(b)] = bytes(b)
    turned = lambda c, j: near(c * math.cos(j * math.pi / 32))
    for c in range(24):
        put(COSC + 256 * c + 128, [24 + turned(c, j) for j in range(128)])
    row = [lambda v: MAP0 + 160 * v if 0 <= v < 64 else SEA, lambda v: MAP1 + 256 * v if 0 <= v < 32 else SEA]
    put(SEA, [3] * 256)
    for v in range(64):
        put(MAP0 + 160 * v, [3] * 96 + [0] * 64)
    for v in range(32):
        put(MAP1 + 256 * v, [3] * 64 + [0] * 32)
    for fy in range(16):
        for fx in range(16):                            # where in the entry the camera is -> pointer to its row of COSC
            x, y = (fx + .5) - 8, (fy + .5) - 8
            for at, unit in (CP, .5), (CP1, 1):         # (32 texels an entry in units of 2 are 16 in units of 1)
                q = COSC + 256 * near(math.hypot(x, y) / unit) + -(near(math.atan2(y, x) / 2 / math.pi * 64) % 64) % 64
                put(at + fy * 16 + fx, [q & 255])
                put(at + 256 + fy * 16 + fx, [q >> 8])
    put(ROWT, [f(row[0](v - 16)) for f in (lambda a: a & 255, lambda a: a >> 8) for v in range(96)] + [f(row[1](v - 16)) for f in (lambda a: a & 255, lambda a: a >> 8) for v in range(64)])
    for m, rows in enumerate((range(SPLIT, ROWS), range(SPLIT))):               # which rows of the map a direction needs
        for k in range(RAYS):
            v = [t.ring[r]["dv"][(k + c) % RAYS] for r in rows for c in range(COLS)]
            put(DVT + 256 * m + k, [16 - max(v)])
            put(DVT + 512 + 256 * m + k, [16 - min(v) + 1])
    put(EVENTS, events())
    return bytes(ram)


def maps(t, i):
    """what only this track has: colour or direction and distance, for both maps, and its marks (MARKS in rings.inc)"""
    m = t.marks[i]
    assert len(m) <= MARKS
    slots = lambda f: bytes([f(q) for q in m] + [0] * (MARKS - len(m)))
    return b"".join(b"".join(q) for q in t.maps[i]) + bytes([len(m)]) + slots(lambda q: q[0] >> 3) + slots(lambda q: q[1] >> 3) + slots(lambda q: q[0] & 255) + slots(lambda q: q[0] >> 8) + \
        slots(lambda q: q[1] & 255) + slots(lambda q: q[1] >> 8) + slots(lambda q: new(230) + 7 * q[2]) + slots(lambda q: q[3]) + slots(lambda q: q[4] & 255) + slots(lambda q: q[4] >> 8)


def with_maps(ram, one):
    """ram.bin with the maps of a track in their places, as ringspread.asm does it"""
    ram, at = bytearray(ram), 0
    for to, rows, wide, step in (MAP0 + 16, 64, 64, 160), (MAP0 + 96, 64, 64, 160), (MAP1 + 16, 32, 32, 256), (MAP1 + 64, 32, 32, 256), (MARK_LIST, 1, 1 + 10 * MARKS, 0):
        for i in range(rows):
            ram[to + i * step - COSC:to + i * step - COSC + wide] = one[at:at + wide]
            at += wide
    assert at == len(one)
    return bytes(ram)


def events():
    """The interrupts of the kerb for 16 phases (the way that we have gone, in steps of 3 texels): 16 bytes for each, what $d022 gets, then as many: the line of the next one (byte 15: that of the first one).
    $d022: bits 4 and 5 say which of the kerb's colours it is (0 far away, 1, 2), kerb_colours puts the colour itself into the lower half; bit 7: next come the sprites, bit 6: next come the texts."""
    kerb = lambda y, ph: 1 + (int((4608 / (y + .5) + ph * 3) // 24) & 1)
    free = lambda q: q + (q - TOP & 7 == 0)                 # in a line in which the VIC fetches characters the change would come in the middle of the next line: a step in the kerb, and a light dot on the later VICs
    colours, lines, most = bytearray(256), bytearray(256), 0
    for ph in range(16):
        e = {free(TOP + y - Y0 - 1): kerb(y, ph) for y in range(KERB_FROM, TEXT - 3 - TOP + Y0) if kerb(y, ph) != kerb(y - 1, ph)}      # before the first one the kerb has the colour of far away
        inside = [q for q in e if SWITCH[0] <= q <= SWITCH[1]]
        at = inside[0] if inside else SWITCH[0] if any(SWITCH[1] < q <= SWITCH[1] + 6 for q in e) else SWITCH[1] - 2
        assert not [q for q in e if at < q < at + 6], (ph, at, sorted(e))
        if at not in e:
            e[at] = e[max(q for q in e if q < at)]
        order = sorted(e)
        assert len(order) < 15 and min(b - a for a, b in zip(order, order[1:])) >= 2
        most = max(most, len(order))
        lines[ph * 16 + 15] = order[0]
        for i, q in enumerate(order):
            final = i == len(order) - 1
            colours[ph * 16 + i] = e[q] << 4 | (0 if final or order[i + 1] != at else 128) | 64 * final
            lines[ph * 16 + i] = TEXT if final else order[i + 1]
    print("interrupts for the kerb and the sprites: at most", most, "in a picture")
    return bytes(colours + lines)


def main():
    os.makedirs(OUT, exist_ok=True)
    fields.make(BUILD)
    program = os.path.join(BUILD, "rings")
    subprocess.run(["gcc", "-O2", "-ffp-contract=off", "-Wall", "-Wno-misleading-indentation", "-Wno-parentheses", "-o", program, os.path.join(HERE, "rings.c"), "-lm"], check=True)
    print(subprocess.run([program, BUILD, "tables", os.path.join(BUILD, "tables.bin")], check=True, capture_output=True, text=True).stdout, end="")
    with open(os.path.join(BUILD, "tables.bin"), "rb") as f:
        t = Tables(f.read())
    banks, of = ring_banks(t)
    two, one = labels("ring_0_0"), labels("ring_%d_0" % WHOLE)
    for r in range(ROWS):
        for first in (0, 90) if r < WHOLE else (0,):
            q, same = labels("ring_%d_%d" % (r, first)), two if r < WHOLE else one
            assert all(q[k] == same[k] for k in (("SC", "PTLO", "ENTLO", "ENTHI", "START") if r < WHOLE else ("SC", "PTLO", "PTHI", "GROUP", "G_AT", "ELO", "QHI", "START")))
    inc = "; written by rings.py\n" + "".join("%s = $%04x\n" % q for q in dict(COSC=COSC, MAP0=MAP0, MAP1=MAP1, CP=CP, CP1=CP1, ROWT=ROWT, DVT=DVT, EVENTS=EVENTS, SCREEN=SCREEN, MARKS=MARK_LIST).items())
    inc += "".join("%s = %d\n" % q for q in dict(ROWS=ROWS, COLS=COLS, SPLIT=SPLIT, WHOLE=WHOLE, FIRST_MARK_ROW=FIRST_MARK_ROW, MOVED=MOVED, MOVE_ROW=MOVE_ROW, SCREEN_LINE=115, BANKS=len(banks) + 2, KERB_FROM=KERB_FROM, ROAD_AT=84, SHORE_AT=184, MARKS_SIZE=1 + 10 * MARKS, GROUND_TOP=TOP, TEXT_LINE=TEXT).items())
    inc += "; zero page\n" + "".join("%s = $%02x\n" % q for q in ZP.items())
    inc += "; in the banks\nENTLO = $%04x\nENTHI = $%04x\nSTART_2 = $%04x\n" % (two["ENTLO"], two["ENTHI"], two["START"])
    inc += "".join("%s = $%04x\n" % (k, one[k]) for k in ("GROUP", "G_AT", "G_DU", "G_LO", "G_HI", "G_SG", "PTLO", "PTHI")) + "".join("%s_1 = $%04x\n" % (k, one[k]) for k in ("SC", "ELO", "EHI", "QLO", "QHI", "START"))
    inc += "MARK_FIND = $8400\nMARK_PAINT = $%04x\n" % PAINT
    inc += "; the marks: what we see of them now, and what is in the colour RAM\n" + "".join("%s = $%04x\n" % q for q in dict(N_ITEMS=STATE, WAS_FROM=STATE + 16, WAS_TO=STATE + 32, WAS_KIND=STATE + 48, mark_colour=STATE + 64, sea_colour=STATE + 67, has=STATE + 68, last_ray=STATE + 69, turned_by=STATE + 70, to_side=STATE + 71, stays=STATE + 72, hurry=STATE + 73, rested=STATE + 74, kept_6=STATE + 75).items())
    inc += "; the banks of each row, the first ring is bank 1; rays 0 to 89, 90 to 179. The program adds its first bank to both tables. The marks are in the two banks behind the last row\n"
    inc += "".join("bank_%d .byte %s\n" % (i, ",".join(str(b[i] + 1) for b in of)) for i in (0, 1)) + "        .cerror bank_1 != bank_0 + ROWS\n"
    with open(os.path.join(OUT, "rings.inc"), "w") as f:
        f.write(inc)
    with open(os.path.join(HERE, "ringmark.asm")) as f:
        text = f.read()
    private = "".join("%s = $%02x\n" % q for q in MARK_ZP.items()) + "SLOTS = 4\nACROSS = 32\nCOLOUR_CHAINS = $%04x\nMARK_0 = %d\nITEM_FROM = $%04x\nITEM_TO = $%04x\nITEM_CHAR = $%04x\n" % (COLOUR_CHAINS, new(230), STATE + 256, STATE + 256 + 64, STATE + 512)
    private += "".join("WIDE_%d = %d\n" % (i, w * 254) for i, w in enumerate((8, 13, 16, 8)))
    private += "".join("MARK_%s = $%04x\n" % (n, MARK_LIST + 1 + MARKS * i) for i, n in enumerate(("X8", "Y8", "XL", "XH", "YL", "YH", "CHAR", "LIES", "WL", "WH")))
    square = [(i - 256) ** 2 // 4 for i in range(512)]
    tables = [("COSINE", [128 + c for c in t.cos]), ("SINE", [128 + c for c in t.sin]), ("SIZE_K", [k // 9 * 4 + s for k, s in enumerate(t.size)]), ("LOG_1", t.log1), ("LOG_2", t.log2), ("HYP", t.hyp), ("TOP_16", t.top[0]), ("TOP_11", t.top[1]), ("TOP_8", t.top[2]),
              ("END_16", t.end[0]), ("END_11", t.end[1]), ("END_8", t.end[2]), ("SQ_LO", [q & 255 for q in square]), ("SQ_HI", [q >> 8 for q in square]), ("COL", b"".join(t.col[FIRST_MARK_ROW:]))]
    small = {"COSINE": " #small_1\n", "SIZE_K": " #small_2\n"}
    for i, name in enumerate(("BOX_FROM_", "BOX_WIDE_")):
        text = text.replace(name, ",".join(str(b[i] - 1 & 255 if i == 0 else b[i]) for b in t.box()))
    mark = assemble(inc[:inc.index("; the banks of each row")] + private + " * = $8000\n .logical $8000\n" + "".join(table(n, list(v)) for n, v in tables if n[:2] == "SQ") + text + "".join(" .align 256\n" + table(n, list(v)) + small.get(n, "") for n, v in tables if n[:2] != "SQ") + " .here\n", "marks")
    assert len(mark) <= 8192 and labels("marks")["find"] == 0x8400
    with open(os.path.join(HERE, "ringpaint.asm")) as f:
        text = f.read()
    paint = assemble(inc[:inc.index("; the banks of each row")] + private + " * = COLOUR_CHAINS\n .logical COLOUR_CHAINS\n .for r = 3, r < ROWS, r += 1\n .for c = COLS - 1, c >= 0, c -= 1\n sta SCREEN + $1800 + 40 * r + c,y\n .endfor\n rts\n .fill 10\n .endfor\n .fill MARK_PAINT - *\n" + text + " .here\n", "paint")
    print("the marks: boxes", t.box()[:20], "paint", len(paint))
    chars = bytearray(2048)
    for c in range(256):
        if c < 251:
            chars[new(c) * 8:new(c) * 8 + 8] = t.chars[c * 8:c * 8 + 8]
    for c in range(4):
        chars[(128 + c) * 8:(128 + c) * 8 + 8] = bytes([c * 0x55] * 8)
    chars[2040:] = b"\xff" * 8                          # 255 is the sea in the sky above the ground too
    out = {"rings.bin": b"".join(banks) + mark.ljust(8192, b"\0") + bytes(COLOUR_CHAINS - 0x8000) + paint.ljust(0xa000 - COLOUR_CHAINS, b"\0"), "ram.bin": memory(t), "chars.bin": bytes(chars), "events.bin": memory(t)[EVENTS - COSC:][:512]}
    for i in range(TRACKS):
        out["maps_%d.bin" % (i + 1)] = maps(t, i)
        out["track_%d.bin" % (i + 1)] = with_maps(out["ram.bin"], maps(t, i))
    for name, data in out.items():
        with open(os.path.join(OUT, name), "wb") as f:
            f.write(data)
        print(name, len(data), "bytes")


if __name__ == "__main__":
    main()
