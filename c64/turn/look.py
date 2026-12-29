"""python3 turn/look.py [--ntsc] [--ram] [TRACK] "wait 3000; shot a; hold right; say": the map that turns in ue2emu with these commands of its control port; "shot x" saves build/turn_x.png,
"hold DIRECTION" and "free" move the stick, "say" prints what happens"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
import emu


class Turn(emu.Ultimate):
    def __init__(self, ram=False, ntsc=False, turbo=False):
        super().__init__(ntsc=ntsc, turbo=turbo, commands=False, reu=not ram)
        self.name = "turn_ram" if ram else "turn"
        self.names = emu.labels(self.name)
        if not ram:
            self.config("REU Size", "16 MB", "C64 and Cartridge Settings")

    def go(self, track=1):
        self.run_crt(self.name)
        self.cmd("wait 2000")
        if self.name == "turn_ram":     # the list of the tracks
            for _ in range(track - 1):
                self.cmd("joy-hold 2 down")
                self.cmd("wait 100")
                self.cmd("joy-release 2")
                self.cmd("wait 100")
            self.cmd("png " + os.path.join(emu.ROOT, "build", "turn_list.png"))
            self.cmd("joy-hold 2 fire")
            self.cmd("wait 100")
            self.cmd("joy-release 2")
        for n in range(200):
            self.cmd("wait 250")
            self.loading = 2 + n / 4
            if self.read(self.names["begin"], 1)[0] == 0x4c and 0 < self.word("pictures") < 1000 and self.word("frames") < 1000:
                return
        raise SystemExit("it does not start")

    def zp(self):
        return b"\0\0" + self.read(2, 0xfe)

    def word(self, name, data=None, count=2, signed=False):
        return int.from_bytes((data or self.zp())[self.names[name]:self.names[name] + count], "little", signed=signed)

    def state(self):
        d = self.zp()
        w = lambda n, c=2, s=False: self.word(n, d, c, s)
        return dict(x=w("px", 3, True) / 8192 + 512, y=w("py", 3, True) / 8192 + 512, yaw=w("yaw") * 360 / 65536, view=w("view") * 360 / 65536, speed=w("speed") / 256 * 50 / 32, tile=w("tile", 1), progress=w("progress", 1), lap=w("lap", 1),
                    frames=w("frames"), pictures=w("pictures"), clock=list(d[self.names["clock"]:self.names["clock"] + 5])[::-1], best=list(d[self.names["best"]:self.names["best"] + 5])[::-1])


def play(u, line, stick=[None]):
    word = line.split()
    if word[0] == "shot":
        u.cmd("png " + os.path.join(emu.ROOT, "build", "turn_%s.png" % word[1]))
    elif word[0] == "say":
        print({k: round(v, 1) if isinstance(v, float) else v for k, v in u.state().items()}, flush=True)
    elif word[0] in ("hold", "free"):
        if stick[0]:
            u.cmd("joy-release 2")
        stick[0] = word[1] if word[0] == "hold" else None
        if stick[0]:
            u.cmd("joy-hold 2 " + stick[0])
    else:
        u.cmd(line.strip())


if __name__ == "__main__":
    with Turn(ram="--ram" in sys.argv, ntsc="--ntsc" in sys.argv) as u:
        u.go(next((int(a) for a in sys.argv[1:-1] if a.isdigit()), 1))
        for line in sys.argv[-1].split(";"):
            play(u, line)
