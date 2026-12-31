"""python3 ring/play.py [--ntsc] [TRACK [PICTURES [EVERY]]]: a race in VICE, driven by a robot (it steers at the points of the way): how many frames each picture is seen; build/ring_N.png every so many pictures"""
import collections
import math
import os
import struct
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
import emu
import vice
import images

PAL = [(0, 0, 0), (255, 255, 255), (129, 51, 56), (117, 206, 200), (142, 60, 151), (86, 172, 77), (46, 44, 155), (237, 241, 113), (142, 80, 41), (85, 56, 0), (196, 108, 113), (74, 74, 74), (123, 123, 123), (169, 255, 159),
       (112, 109, 235), (178, 178, 178)]


class Ring(emu.Vice):
    def __init__(self, ntsc=False, cycles=3 * 10 ** 9, more=()):
        super().__init__(os.path.join(emu.ROOT, "build", "ring.crt"), ntsc=ntsc, cycles=cycles, more=more)
        self.n, self.ids, self.stick, self.ntsc = emu.labels("ring"), None, None, ntsc

    def pc(self, address):
        self.ids = self.ids or vice.ids_of(self)
        self.send(0x32, b"\0" + (1).to_bytes(2, "little") + bytes((3, self.ids["PC"])) + address.to_bytes(2, "little"))
        self.answer(0x31)

    def start(self, track, go=True):
        n = self.n
        self.run_to(n["title"])
        self.write(n["track"], [track - 1])
        self.write(n["turned"], [0])
        self.pc(n["again"])
        self.run_to(n["main"])
        if go:
            self.write(n["timer"], [1])
        self.stick = n["read_joy"]
        assert self.read(self.stick, 3) == b"\xad\x00\xdc"
        self.way = self.read(n["way_x"], 48), self.read(n["way_y"], 48), self.read(n["way_n"])[0]

    def hold(self, value):
        """up 1, down 2, left 4, right 8, fire 16"""
        self.write(self.stick, (0xa9, 255 - value, 0xea))

    def zp(self):
        return b"\0\0" + self.read(2, 0xfe)

    def picture(self, path, zoom=2):
        self.send(0x84, b"\1\0")
        b = self.answer(0x84)[1]
        w, h, x, y = struct.unpack("<HHHH", b[4:12])
        d = b[-w * h:]
        images.save(path, [[PAL[c & 15] for c in d[q * w + x - 32:q * w + x + 352]] for q in range(y - 20, y + 220)], zoom)

    def steer(self, low, off_way=0, more=0):
        n, (wx, wy, wn) = self.n, self.way
        px, py, i = (self.read(n[k])[0] for k in ("px_h", "py_h", "nxt"))
        if math.hypot(wx[i] - px, wy[i] - py) < 14:
            i = (i + 1) % wn
        off = (math.atan2(wx[i] - px, py - wy[i]) * 128 / math.pi - low[n["yaw"] + 1] + 128 + off_way) % 256 - 128
        self.hold((8 if off > 5 else 4 if off < -5 else 0) + more)


if __name__ == "__main__":
    words = [int(a) for a in sys.argv[1:] if a.isdigit()]
    track, count, every = (words + [1, 200, 40][len(words):])[:3]
    with Ring("--ntsc" in sys.argv) as v:
        v.start(track)
        n, seen, last = v.n, collections.Counter(), None
        for k in range(count):
            v.run_to(n["main"])
            low = v.zp()
            if last is not None:
                seen[(low[n["grounds"]] - last) % 256] += 1
            last = low[n["grounds"]]
            v.steer(low)
            if k % every == every - 1:
                v.run_to(n["at_text"])
                v.picture(os.path.join(emu.ROOT, "build", "ring_%d.png" % (k // every)))
                w = lambda x, c=1: int.from_bytes(low[n[x]:n[x] + c], "little")
                print(k, dict(speed=w("speed", 2) / 256, lap=w("lap"), place=w("place"), surface=w("surface"), nxt=v.read(n["nxt"])[0], look=w("look", 2) >> 8), flush=True)
        total = sum(seen.values())
        print("frames for each picture", dict(sorted(seen.items())), "so %.1f a second" % ((60 if v.ntsc else 50) / (sum(k * c for k, c in seen.items()) / total)))
