"""python3 tools/test_two.py [--ntsc] [--pictures folder]: two robots drive a whole race on the split screen in ue2emu, the second one a little worse.
Prints laps, places, the slowest picture and the late lines; then both go back to the menu."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import gen

label = emu.labels("race_emu")
way = [(x * 16, y * 16) for x, y in gen.curve()]
folder = sys.argv[sys.argv.index("--pictures") + 1] if "--pictures" in sys.argv else None
SIZE = label["own_end"] - label["speed"]


def turn_to(a, b):
    return (b - a + 32768) % 65536 - 32768


class Player:
    def __init__(self, u, number):
        self.u, self.number, self.port, self.held, self.lap = u, number, 2 - number, None, 0

    def look(self, page, other):
        self.at = self.number ^ page[label["flip"] - 2]     # where it is now
        self.page, self.own = page, other if self.at else page[label["speed"] - 2:][:SIZE]

    def own_of(self, name, size=1):
        at = label[name] - label["speed"]
        return int.from_bytes(self.own[at:at + size], "little")

    def place_of(self, name):
        at = label[name] - 2 + 6 * self.at
        return int.from_bytes(self.page[at:at + 3], "little") / 16384

    def item(self):
        return self.page[label["item"] - 2 + self.at]

    def drive(self):
        x, y, yaw = self.place_of("pos_x"), self.place_of("pos_y"), self.own_of("yaw", 2)
        i = min(range(len(way)), key=lambda k: (way[k][0] - x) ** 2 + (way[k][1] - y) ** 2)
        p = way[(i + (10 if self.number == 0 else 14)) % len(way)]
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
            a = u.read(2, 250)
            b = u.read(label["other"], SIZE)
            if a[label["place"] - 2] != b[label["place"] - label["speed"]]:
                break
        return a, b

    u.run("race_emu")
    u.cmd("wait 7000")
    u.cmd("joy 2 up 100")
    u.cmd("wait 200")
    u.cmd("joy 2 fire 100")
    both = Player(u, 0), Player(u, 1)
    worst, shots, slow, states = 0, 0, [], []
    for step in range(4000):
        page, other = read()
        for p in both:
            p.look(page, other)
        states = [p.own_of("state") for p in both]
        if states == [3, 3]:
            break
        took = int.from_bytes(u.read(label["took"], 3), "little")
        slow.append(took)
        for p in both:
            p.drive()
        u.cmd("wait 30")
        if folder and step % 60 == 30:
            u.cmd("png " + os.path.abspath(os.path.join(folder, "t%02d.png" % shots)))
            shots += 1
    slow.sort()
    late, rate = u.read(label["slips"])[0], u.read(label["rate"])[0]
    print("places %s, states %s, picture ms: middle %.1f, 95 %% %.1f, worst %.1f, late lines %d, pictures a second %d"
          % ([p.own_of("place") for p in both], states, slow[len(slow) // 2] / 1000, slow[len(slow) * 95 // 100] / 1000, slow[-1] / 1000, late, rate))
    for p in both:
        u.cmd("joy-release %d" % p.port)
    u.cmd("wait 5000")
    if folder:
        u.cmd("png " + os.path.abspath(os.path.join(folder, "end.png")))
    u.cmd("joy 2 down 100")
    u.cmd("wait 500")
    if folder:
        u.cmd("png " + os.path.abspath(os.path.join(folder, "menu.png")))
    menu = u.read(label["state"])[0] == 0 and u.read(label["split"])[0] == 0
    print("back in the menu:", menu)
sys.exit(states != [3, 3] or not menu)
