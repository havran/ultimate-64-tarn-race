"""python3 spin/look.py [--ring] [--ntsc] [--turbo] [TRACK] "wait 3000; shot a; hold right; say": the race on the map that turns (--ring: the one in 3D, ../ring) in ue2emu, from the title on into the race on TRACK (0: stay in the title), then these
commands of its control port; "shot x" saves build/spin_x.png (ring_x.png), "hold DIRECTION" and "free" move the stick, "say" prints what happens"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
import emu

KIND = "ring" if "--ring" in sys.argv else "spin"


class Spin(emu.Ultimate):
    def __init__(self, ntsc=False, turbo=False):
        super().__init__(ntsc=ntsc, turbo=turbo, commands=False, reu=False)
        self.names, self.stick = emu.labels(KIND), None
        self.whole = "--whole" in sys.argv          # in the cartridge with the three races

    def choose(self):
        """The first screen of the cartridge: is it there? Then the second race"""
        names = emu.labels("cart")
        for _ in range(40):
            self.cmd("wait 250")
            if self.read(names["launcher"], 4) == b"\xa9\0\x85" + bytes([names["turbo_in"]]) and self.read(0xd011)[0] & 0x7f == 0x3b:
                break
        else:
            raise SystemExit("no first screen")
        for c in "wait 300", "joy 2 right 100", "wait 300", "joy 2 fire 100":
            self.cmd(c)

    def go(self, track=1, wait=True):
        """To the title, and into a race"""
        self.run_crt("tarn-race" if self.whole else KIND)
        if self.whole:
            self.choose()
        for _ in range(100):
            self.cmd("wait 250")
            if self.read(self.names["menu"], 3) == self.title() and self.read(0xd015)[0] == 255:
                break
        else:
            raise SystemExit("no title")
        self.cmd("wait 300")
        if track:
            self.start(track)

    def title(self):
        with open(os.path.join(emu.ROOT, "build", KIND, "program.bin"), "rb") as f:
            f.seek(self.names["menu"] - 0x400)
            return f.read(3)

    def start(self, track):
        for _ in range(track - 1):
            self.cmd("joy 2 right 100")
            self.cmd("wait 300")
        self.cmd("joy 2 fire 100")
        for _ in range(100):
            self.cmd("wait 100")
            if self.of("state") == 1 and self.read(self.names["menu"], 3) != self.title():      # the map lies there now
                return
        raise SystemExit("no race")

    def zp(self):
        return b"\0\0" + self.read(2, 0xfe)

    def of(self, name, count=1, data=None, signed=False):
        a = self.names[name]
        return int.from_bytes(data[a:a + count] if data else self.read(a, count), "little", signed=signed)

    def state(self):
        d, r = self.zp(), self.read(0x200, 0x200)
        w = lambda n, c=1, s=False: self.of(n, c, d, s)
        q = lambda n, i=0: r[self.names[n] - 0x200 + i]
        return dict(x=q("px_h") * 4 + q("px_l") / 64, y=q("py_h") * 4 + q("py_l") / 64, yaw=w("yaw", 2) * 360 / 65536, view=w("view" if KIND == "spin" else "look", 2) * 360 / 65536, speed=w("speed", 2) / 256, tile=w("tile"), surface=w("surface"),
                    state=w("state"), lap=w("lap"), place=w("place"), nxt=q("nxt"), item=q("item"), frames=w("frames", 2) if KIND == "spin" else w("frames"), pictures=w("pictures", 2) if KIND == "spin" else w("pic_no"), time=w("total") / 100 + d[self.names["total"] + 1] + 60 * d[self.names["total"] + 2],
                    others=[(q("px_h", i) * 4, q("py_h", i) * 4) for i in range(1, 8)])

    def hold(self, stick):
        if stick != self.stick:
            if self.stick:
                self.cmd("joy-release 2")
            if stick:
                self.cmd("joy-hold 2 " + stick)
            self.stick = stick

    def shot(self, name):
        self.cmd("png " + os.path.join(emu.ROOT, "build", KIND + "_%s.png" % name))

    def play(self, line):
        word = line.split()
        if not word:
            return
        if word[0] == "shot":
            self.shot(word[1])
        elif word[0] == "say":
            print({k: round(v, 1) if isinstance(v, float) else v for k, v in self.state().items()}, flush=True)
        elif word[0] in ("hold", "free"):
            self.hold(" ".join(word[1:]) or None)
        else:
            self.cmd(line.strip())


if __name__ == "__main__":
    with Spin(ntsc="--ntsc" in sys.argv, turbo="--turbo" in sys.argv) as u:
        u.go(next((int(a) for a in sys.argv[1:-1] if a.isdigit()), 1))
        for line in sys.argv[-1].split(";"):
            u.play(line)
