"""python3 ring/sheet.py OUT FILE...: pictures (384 x 240 points, zoom 2) beside each other, half as large, three in a row"""
import struct
import sys
import zlib

import images


def read(path):
    b, p, d = open(path, "rb").read(), 8, b""
    while p < len(b):
        n, k = struct.unpack(">I4s", b[p:p + 8])
        if k == b"IHDR":
            w, h = struct.unpack(">II", b[p + 8:p + 16])
        d += b[p + 8:p + 8 + n] if k == b"IDAT" else b""
        p += n + 12
    d = zlib.decompress(d)
    return [[tuple(d[y * (3 * w + 1) + 1 + 3 * x:y * (3 * w + 1) + 4 + 3 * x]) for x in range(0, w, 2)] for y in range(0, h, 2)]


pics = [read(f) for f in sys.argv[2:]]
while len(pics) % 3:
    pics.append([[(0, 0, 0)] * len(pics[0][0])] * len(pics[0]))
images.save(sys.argv[1], [sum((p[y] for p in pics[i:i + 3]), []) for i in range(0, len(pics), 3) for y in range(len(pics[0]))])
