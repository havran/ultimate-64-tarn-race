"""What the tests of the disk share: ue2emu with build/tarn-race.d64 in its drive"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "tools"))
import emu

IMAGE = os.path.join(emu.ROOT, "build", "tarn-race.d64")


def labels(*path):
    with open(os.path.join(emu.ROOT, "build", *path)) as f:
        return {m[1]: int(m[3], 16 if m[2] else 10) for m in re.finditer(r"^(\w+)\s*=\s*(\$?)([0-9a-f]+)\s*$", f.read(), re.M)}


class Machine(emu.Ultimate):
    def insert(self, image=IMAGE, mode="readwrite"):
        with open(image, "rb") as f:
            self.ask("POST", "drives/a:mount?type=d64&mode=" + mode, f.read())

    def do(self, *lines):
        for c in lines:
            self.cmd(c)

    def boot_disk(self):
        """-> the first screen is there"""
        self.do("wait 500", 'type load"*",8,1', "key return 60")
        self.until(lambda: self.read(0xcc)[0] == 0, "the first file")
        self.do("wait 300", "type run", "key return 60")
        return self.until(self.first_screen, "the first screen")

    def first_screen(self):
        return self.read(0xc000, 4) == self.first[:4] and self.read(0xd011)[0] & 0x7f == 0x3b

    @property
    def of(self):
        return labels("disk", "first.lbl")

    @property
    def first(self):
        with open(os.path.join(emu.ROOT, "build", "disk", "first.bin"), "rb") as f:
            return f.read()

    def until(self, ready, what, seconds=60, step=200):
        """-> ms, about"""
        for i in range(int(seconds * 1000 / step)):
            if ready():
                return i * step
            self.cmd("wait %d" % step)
        self.cmd("png " + os.path.join(emu.ROOT, "build", "disk", "failed.png"))
        raise SystemExit("WRONG: %s does not come (build/disk/failed.png)" % what)
