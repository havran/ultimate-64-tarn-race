"""python3 tools/test_sky.py [--ntsc]: takes 60 pictures and looks whether the upper and the lower colour of the sky are right in all of them, while one drives in circles"""
import collections
import os
import struct
import sys
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu
import play


def pixels(name, points):
    data, at, body = open(name, "rb").read(), 8, b""
    while at < len(data):
        size, kind = struct.unpack(">I4s", data[at:at + 8])
        if kind == b"IHDR":
            wide, _, depth, colour = struct.unpack(">IIBB", data[at + 8:at + 18])
        if kind == b"IDAT":
            body += data[at + 8:at + 8 + size]
        at += size + 12
    n = {2: 3, 6: 4, 0: 1, 3: 1}[colour]
    raw, line, old, out = zlib.decompress(body), wide * n, bytearray(wide * n), {}
    for y in range(max(p[1] for p in points) + 1):
        kind, row = raw[y * (line + 1)], bytearray(raw[y * (line + 1) + 1:(y + 1) * (line + 1)])
        for i in range(line):
            a, b, c = row[i - n] if i >= n else 0, old[i], old[i - n] if i >= n else 0
            p = a + b - c
            row[i] = (row[i] + (0, a, b, (a + b) // 2, min((abs(p - a), 0, a), (abs(p - b), 1, b), (abs(p - c), 2, c))[2])[kind]) & 255
        for x, q in points:
            if q == y:
                out[x, q] = tuple(row[x * n:x * n + n][:3])
        old = row
    return tuple(out[p] for p in points)


ntsc = "--ntsc" in sys.argv
seen = collections.Counter()
name = os.path.join(emu.ROOT, "build", "sky_test%s.png" % ntsc)
with emu.Ultimate(ntsc=ntsc, turbo=True, reu=True) as u:
    play.run(u)
    u.cmd("wait 500")
    u.cmd("joy 2 fire 100")
    u.cmd("wait 5000")
    u.cmd("joy-hold 2 right")        # in circles
    for i in range(60):
        u.cmd("wait 47")
        u.cmd("png " + name)
        seen[pixels(name, [(1160, 86 if ntsc else 146), (400, 318 if ntsc else 352)])] += 1
os.remove(name)
for k, n in seen.items():
    print(n, k)
sys.exit(len(seen) != 1)
