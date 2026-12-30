"""What rings.c needs of a track: for 513 x 513 points (each 2 texels) how far they are outside of the road and outside of the ice; the way; the marks on the ground. Kept in the folder that rings.py gives it."""
import hashlib
import math
import multiprocessing
import os
import sys
from array import array

HERE = os.path.dirname(os.path.abspath(__file__))
RACE = os.environ.get("TARN_TOOLS")                                    # the folder tools of the race for the Ultimate: beside c64, in which this stands somewhere; or TARN_TOOLS
if not RACE:
    c64 = HERE
    while os.path.basename(c64) != "c64":
        assert c64 != os.path.dirname(c64), "put this into the folder c64 of the race, or set TARN_TOOLS"
        c64 = os.path.dirname(c64)
    RACE = os.path.join(os.path.dirname(c64), "tools")
sys.path.insert(0, RACE)
import gen  # noqa: E402  (that of the race in 3D: ../../tools/gen.py)
import tracks  # noqa: E402

N, STEP = 513, 2
KINDS = "pads", "ramps", "line"
WAY = 4                                                               # texels from one point of the way to the next


def row(job):
    i, y = job
    if row.track != i:
        row.track, row.at = i, gen.fields(tracks.TRACKS[i])
    a = array("f")
    for x in range(N):
        a.extend(row.at(x * STEP / 16 + 1e-6, y * STEP / 16 + 1e-6)[:2])
    return a.tobytes()


row.track = None


def way(t):
    """-> points of the way, texels: x, y, direction (0 = east, clockwise)"""
    curve = [(x * 16, y * 16) for x, y in tracks.curve(t)]
    ends = gen.length(curve)
    n, out, k = round(ends[-1] / WAY), [], 0
    for i in range(n):
        s = i * ends[-1] / n
        while ends[k + 1] <= s:
            k += 1
        (ax, ay), (bx, by) = curve[k], curve[(k + 1) % len(curve)]
        q = (s - ends[k]) / (ends[k + 1] - ends[k])
        out.append((ax + (bx - ax) * q, ay + (by - ay) * q))
    return [(x, y, math.atan2(out[(i + 2) % n][1] - out[i - 2][1], out[(i + 2) % n][0] - out[i - 2][0])) for i, (x, y) in enumerate(out)]


def marks(t):
    """-> (kind, tiles, x, y): the middle of each mark, texels. Two tiles side by side are one mark"""
    out, curve = [], tracks.curve(t)
    for kind, name in enumerate(KINDS[:2]):
        tiles = gen.on_way(curve, gen.length(curve), t[name])
        while tiles:
            a, b = tiles[0], tiles[1] if len(tiles) > 1 else (-9, -9)
            two = abs(a[0] - b[0]) + abs(a[1] - b[1]) == 1
            b = b if two else a
            out.append((kind, 1 + two, (a[0] + b[0]) * 8 + 8, (a[1] + b[1]) * 8 + 8))
            tiles = tiles[1 + two:]
    x, y = t["line"]
    out.append((2, round(t["half"] * 2), round(min((p for p in curve if abs(p[0] - x) < 4), key=lambda p: abs(p[1] - y))[0] * 16), y * 16 + 8))
    return out


def make(folder):
    """Writes field_N.bin and way_N.txt into this folder, if they are not there or older than the tracks"""
    os.makedirs(folder, exist_ok=True)
    sources = [os.path.abspath(__file__), os.path.join(RACE, "gen.py"), os.path.join(RACE, "tracks.py")]
    name = os.path.join(folder, "fields.md5")
    now = hashlib.md5(b"".join(open(f, "rb").read() for f in sources)).hexdigest()
    if os.path.exists(name) and open(name).read() == now:
        return
    with multiprocessing.Pool() as pool:
        for i, t in enumerate(tracks.TRACKS):
            with open(os.path.join(folder, "field_%d.bin" % (i + 1)), "wb") as f:
                f.write(b"".join(pool.map(row, [(i, y) for y in range(N)], 8)))
            w, m = way(t), marks(t)
            with open(os.path.join(folder, "way_%d.txt" % (i + 1)), "w") as f:
                f.write("%r %d %d\n" % (t["half"] * 16, len(w), len(m)) + "".join("%r %r %r\n" % p for p in w) + "".join("%d %d %d %d\n" % q for q in m))
    with open(name, "w") as f:
        f.write(now)


if __name__ == "__main__":
    make(os.path.join(HERE, "build"))
