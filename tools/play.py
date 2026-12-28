"""What the tests share: --track 1 to 4, how one starts a race on it, and where on the way somebody is."""
import math
import sys

import tracks

TRACK = 1
if "--track" in sys.argv:
    k = sys.argv.index("--track")
    TRACK = int(sys.argv[k + 1])
    del sys.argv[k:k + 2]
POINTS = tracks.TRACKS[TRACK - 1]["points"]


def start(u, players=1, fire=True, wait=7000):
    """Runs the program, chooses the track and how many play, and presses fire"""
    u.run("race_emu")
    u.cmd("wait %d" % wait)
    for _ in range(TRACK - 1):
        u.cmd("joy 2 right 100")
        u.cmd("wait 400")
    if players == 2:
        u.cmd("joy 2 up 100")
        u.cmd("wait 200")
    if fire:
        u.cmd("joy 2 fire 100")


class Way:
    """The middle of the road in texels. Where it crosses itself, only what is near the last place counts"""

    def __init__(self):
        self.points = [(x * 16, y * 16) for x, y in tracks.curve(tracks.TRACKS[TRACK - 1])]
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
