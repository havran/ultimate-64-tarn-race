"""python3 tools/test_two.py [--track 1] [--ntsc] [--pictures folder]: two robots drive a whole race on the split screen in ue2emu, the second one a little worse.
Prints laps and places (it stops the machine for each reading, so late lines mean nothing); then both go back to the menu."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play

label = emu.labels("race_emu")
folder = sys.argv[sys.argv.index("--pictures") + 1] if "--pictures" in sys.argv else None
SIZE = label["own_end"] - label["speed"]


def turn_to(a, b):
    return (b - a + 32768) % 65536 - 32768


class Player:
    def __init__(self, u, number):
        self.u, self.number, self.port, self.held, self.lap, self.way = u, number, 2 - number, None, 0, play.Way()

    def look(self, n):
        self.at = self.number ^ n("flip")                   # where it is now
        self.n, self.own = n, n.bytes("other" if self.at else "speed", SIZE)

    def own_of(self, name, size=1):
        at = label[name] - label["speed"]
        return int.from_bytes(self.own[at:at + size], "little")

    def item(self):
        return self.n("item", 1, self.at)

    def drive(self):
        (x, y), yaw = self.n.place(self.at), self.own_of("yaw", 2)
        p = self.way.at(self.way.find(x, y) + (10 if self.number == 0 else 14))
        aim = math.atan2(p[0] - x, y - p[1]) / 2 / math.pi * 65536 % 65536
        error = turn_to(yaw + 3 * turn_to(0, self.own_of("turn", 2)), aim)
        want = "right" if error > 700 else "left" if error < -700 else ""
        if self.item() and not self.held:
            want = "up"
        if want != self.held:
            self.u.cmd("joy-release %d" % self.port)
            if want:
                self.u.cmd("joy-hold %d %s" % (self.port, want))
            self.held = want
        if self.own_of("lap") != self.lap:
            self.lap = self.own_of("lap")
            t = self.own_of("total", 3)
            print("player %d: lap %d, place %d, total %d:%02d.%02d" % (self.number + 1, self.lap, self.own_of("place"), t >> 16, t >> 8 & 255, t & 255), flush=True)


with emu.Ultimate(ntsc="--ntsc" in sys.argv, turbo=True, reu=True) as u:
    def read():
        for _ in range(20):     # while the second one is worked on, both have changed places. Never both in the same place, so that tells a mixed pair
            n = play.Look(u, True)
            if n("place") != n("other", 1, label["place"] - label["speed"]):
                break
        return n

    play.start(u, 2)
    both = Player(u, 0), Player(u, 1)
    shots, states = 0, []
    for step in range(6000):
        n = read()
        for p in both:
            p.look(n)
        states = [p.own_of("state") for p in both]
        if states == [3, 3]:
            break
        for p in both:
            p.drive()
        u.cmd("wait 30")
        if folder and step % 60 == 30:
            u.cmd("wait 100")       # the frame in which the machine was stopped is broken
            u.cmd("png " + os.path.abspath(os.path.join(folder, "t%02d.png" % shots)))
            shots += 1
    late, rate = u.read(label["slips"])[0], u.read(label["rate"])[0]
    print("places %s, states %s, late lines %d, pictures a second %d" % ([p.own_of("place") for p in both], states, late, rate))
    for p in both:
        u.cmd("joy-release %d" % p.port)
    print("\n".join(play.table(u)[0]))
    if folder:
        u.cmd("png " + os.path.abspath(os.path.join(folder, "end.png")))
    u.cmd("joy 2 down 100")
    u.cmd("wait 500")
    if folder:
        u.cmd("png " + os.path.abspath(os.path.join(folder, "menu.png")))
    menu = u.read(label["state"])[0] == 0 and u.read(label["split"])[0] == 0
    harm = play.letters(u)
    print("back in the menu: %s, wrong bytes in the characters: %d" % (menu, harm))
sys.exit(states != [3, 3] or not menu or harm > 0)
