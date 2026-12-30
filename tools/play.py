"""What the tests share: --track 1 to 4, how one starts a race on it, and where on the way somebody is."""
import math
import sys

import emu
import tracks

LABEL = emu.labels("race_emu")
CRAFTS = LABEL["CRAFTS"]
TRACK = 1
if "--track" in sys.argv:
    k = sys.argv.index("--track")
    TRACK = int(sys.argv[k + 1])
    del sys.argv[k:k + 2]
POINTS = tracks.TRACKS[TRACK - 1]["points"]


def run(u, longest=12000):
    """Runs the program and presses fire when it asks for a name -> the title is there"""
    u.run("race_emu")
    for _ in range(longest // 250):
        u.cmd("wait 250")
        rows = text(u, 8, 3)
        if "LETTER" in rows[0]:
            u.cmd("joy 2 fire 100")
        if "N - NAMES" in rows[2]:
            break
    else:
        raise RuntimeError("no title: %s" % rows)
    u.cmd("wait 300")


def start(u, players=1, wait=500):
    """Runs the program, chooses the track and how many play, and presses fire"""
    run(u)
    u.cmd("wait %d" % wait)
    for _ in range(TRACK - 1):
        u.cmd("joy 2 right 100")
        u.cmd("wait 100")
    if players == 2:
        u.cmd("joy 2 up 100")
        u.cmd("wait 200")
    u.cmd("joy 2 fire 100")


SIGNS = "0123456789 ABCDEFGHIJKLMNOPQRSTUVWXYZ" + "_" * 11 + "#.:/=-!+" + "_" * 200


def text(u, first, rows):
    """Rows of characters from the screen"""
    codes = u.read(0x400 + 40 * first, 40 * rows)
    return ["".join(SIGNS[c] for c in codes[40 * i:40 * i + 40]) for i in range(rows)]


def table(u, longest=60):
    """Waits until all are at the finish -> the table with the three rows below it, the times in seconds"""
    for _ in range(longest * 2):
        if u.read(LABEL["home_n"])[0] == CRAFTS:
            break
        u.cmd("wait 500")
    u.cmd("wait 2000")              # before that it does not take the stick
    rows = text(u, 0, 11)
    return rows, [seconds(r[17:24]) for r in rows[:8]]


def seconds(t):
    return int(t[0]) * 60 + float(t[2:7]) if t[0] in "0123456789" else 9999


def letters(u):
    """How many bytes of the characters are not as they should be; the three sprites between them change"""
    good = open(emu.ROOT + "/build/chars.bin", "rb").read()
    now = b"".join(u.read(0x800 + i, 250) for i in range(0, 1000, 250))
    strips = {a + i for a in (0x140, 0x1c0, 0x200) for i in range(64)}
    return sum(a != b for i, (a, b) in enumerate(zip(good, now)) if i not in strips)


class Look:
    """The variables: the zero page and the tables of all racers. n(name, bytes, how far behind it), list(name, how many)"""

    def __init__(self, u, pause=False):
        a, b = LABEL["tables"], LABEL["vars_end"]
        if pause:                       # both parts of the same moment; the clock of the pictures goes on, so "took" is wrong then
            u.again("PUT", "machine:pause")
        self.parts = (2, u.read(2, 250)), (a, u.read(a, b - a))
        if pause:
            u.again("PUT", "machine:resume")

    def bytes(self, name, count=1, more=0):
        for start, part in self.parts:
            at = LABEL[name] + more - start
            if 0 <= at and at + count <= len(part):
                return part[at:at + count]
        raise KeyError(name)

    def __call__(self, name, count=1, more=0):
        return int.from_bytes(self.bytes(name, count, more), "little")

    def place(self, who):
        """in texels"""
        return self("pos_x", 3, 6 * who) / 16384, self("pos_x", 3, 6 * who + 3) / 16384


class Way:
    """The middle of the road in texels. Where it crosses itself, only what is near the last place counts"""

    def __init__(self, track=0):
        self.points = [(x * 16, y * 16) for x, y in tracks.curve(tracks.TRACKS[(track or TRACK) - 1])]
        self.last = None

    def find(self, x, y):
        n = len(self.points)
        d = lambda k: math.dist(self.points[k % n], (x, y))
        near = range(n) if self.last is None else range(self.last - 60, self.last + 100)
        i = min(near, key=d) % n
        if d(i) > 120:
            i = min(range(n), key=d)
        self.last = i
        return i

    def far(self, x, y):
        return min(math.dist(p, (x, y)) for p in self.points)

    def at(self, i):
        return self.points[i % len(self.points)]


class Robot:
    """Drives along the way: what the joystick does next"""

    def __init__(self, way, drift, items):
        self.way, self.drift, self.items = way, drift, items
        self.held, self.sliding, self.slides = None, False, 0

    def steer(self, u, n):
        turn_to = lambda a, b: (b - a + 32768) % 65536 - 32768
        (x, y), yaw, race = n.place(0), n("yaw", 2), n("state") == 2
        i = self.way.find(x, y)
        aim = lambda d: math.atan2(self.way.at(i + d)[0] - x, y - self.way.at(i + d)[1]) / 2 / math.pi * 65536 % 65536
        error = turn_to(yaw + 3 * turn_to(0, n("turn", 2)), aim(10))
        curve = turn_to(aim(8), aim(24))
        want = "right" if error > 700 else "left" if error < -700 else ""
        if self.drift and race:
            if not self.sliding and abs(curve) > 4500 and want and (curve > 0) == (want == "right") and n("surface") == 0:
                self.sliding, self.slides = True, self.slides + 1
            elif self.sliding and (abs(curve) < 1500 or n("drift") and abs(error) > 7000):
                self.sliding = False
            if self.sliding:
                want = "+".join(w for w in ("fire", want) if w)
        if self.items and n("item") and self.held != "up":
            want = "up"
        if want != self.held:
            u.cmd("joy-release 2")
            if want:
                u.cmd("joy-hold 2 " + want)
            self.held = want
