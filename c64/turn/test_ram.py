"""python3 turn/test_ram.py [--ntsc] [PLACES [TRACK]]: the map without a REU in VICE: at places and angles by lot (many near the road, some beyond the border) the screen is compared with the model
(gen_ram.py), also what ground_at says, and the cycles are counted"""
import json
import math
import os
import random
import sys

import gen_ram
sys.path.insert(0, os.path.join(gen_ram.ROOT, "tools"))
import emu
import tracks


def main():
    count, track = ([int(a) for a in sys.argv[1:] if a.isdigit()] + [150, 1][len([a for a in sys.argv[1:] if a.isdigit()]):])[:2]
    rnd = random.Random(5)
    what, far = gen_ram.world(tracks.TRACKS[track - 1])
    _, table = gen_ram.characters()
    with open(os.path.join(gen_ram.ROOT, "build", "turn", "track_%d.json" % track)) as f:
        way = json.load(f)
    n = emu.labels("turn_ram")
    wrong = ground = 0
    same, turned, edges, most = [], [], [], 0
    with emu.Vice(os.path.join(gen_ram.ROOT, "build", "turn_ram.crt"), ntsc="--ntsc" in sys.argv, cycles=10 ** 9) as v:
        choose(v, n, track)
        code = [0x78]                               # sei, the picture, the ground
        t = 0x02c0
        old = None
        for k in range(count):
            a = old if old is not None and k % 3 == 0 else rnd.randrange(64)
            if k % 8:
                i = rnd.randrange(way["n"])
                x, y = way["x"][i] + rnd.gauss(0, 60), way["y"][i] + rnd.gauss(0, 60)
            else:
                x, y = rnd.uniform(0, 1024), rnd.uniform(0, 1024)
            px, py = (max(-16384, min(16383, round((q - 512) * 32))) for q in (x, y))
            v.write(n["px"], b"\0" + px.to_bytes(2, "little", signed=True) + b"\0" + py.to_bytes(2, "little", signed=True))
            # the timers of CIA 2 count the cycles
            code = [0x78, 0xa9, 0xff, 0x8d, 4, 0xdd, 0x8d, 5, 0xdd, 0x8d, 6, 0xdd, 0x8d, 7, 0xdd, 0xa9, 0x59, 0x8d, 0x0f, 0xdd, 0xa9, 0x19, 0x8d, 0x0e, 0xdd,
                    0xa9, a, 0x20, n["find_place"] & 255, n["find_place"] >> 8, 0xa9, 0, 0x8d, 0x0e, 0xdd,
                    0xa2, n["px"], 0xa0, n["py"], 0x20, n["ground_at"] & 255, n["ground_at"] >> 8]
            at = t
            v.write(at, code + [0x4c, at + len(code) & 255, at + len(code) >> 8])
            v.send(0x32, (1).to_bytes(2, "little") + b"\x04\x03\x00" + t.to_bytes(2, "little")) if False else None
            pc(v, t)
            v.run_to(t + len(code))
            timer = v.read(0xdd04, 4)
            cycles = 0xffffffff - int.from_bytes(timer, "little")
            (turned if a != old else same).append(cycles)
            old = a
            u, w, sx, sy = gen_ram.anchor(px, py, a)
            want, e = gen_ram.picture(what, far, table, u, w, a)
            edges.append(e)
            # beyond the left border another page than in the model can come before the row: also sea
            screen = 0x4400 if v.read(n["draw_to"])[0] >= 0x45 else 0x4000
            got = v.read(screen, 640)
            bad = sum(p != q and max(p, q) >= gen_ram.ROAD for r in range(16) for p, q in zip(got[r * 40:r * 40 + 39], want[r]))
            if bad or (v.read(n["make_x"])[0] & 7, v.read(n["make_y"])[0]) != (sx, sy):
                wrong += 1
                if wrong < 4:
                    print("at %.1f %.1f, angle %d: %d characters wrong; scrolling %d %d, model %d %d" % (x, y, a, bad, v.read(n["make_x"])[0] & 7, v.read(n["make_y"])[0], sx, sy))
            tile = v.read(n["tile"])[0]
            ground += tile != below(what, far, px, py)
    print("%d places: %d pictures wrong, %d times another ground; edges %.0f, at most %d" % (count, wrong, ground, sum(edges) / count, max(edges)))
    for name, c in ("the same angle", same), ("a new angle", turned):
        print("%s: %.0f cycles, at most %d" % (name, sum(c) / len(c), max(c)))


def choose(v, n, track):
    """Past the list of the tracks"""
    cart = emu.labels("turn_ram_cart")
    v.run_to(cart["listed"])
    v.write(cart["chosen"], [track - 1])
    pc(v, cart["picked"])
    v.run_to(n["work"])


def below(what, far, px, py):
    x, y = (px >> 8) + 64, (py >> 8) + 64
    b = what[y][x]
    if b < 128:
        return gen_ram.GROUND[b]
    k = ((px & 255) * 7 >> 8) + 7 * ((py & 255) * 7 >> 8)
    s = far[y][x] + gen_ram.near[k][b & 31] - gen_ram.MIDDLE - gen_ram.BIAS
    return (0 if s < 2 else 1) if b < 192 else 1 if s < 0 else 6


def pc(v, address):
    """The program counter: the number of that register is asked for once"""
    if not hasattr(v, "pc_id"):
        v.send(0x83, b"\0")
        body = v.answer(0x83)[1]
        at = 2
        for _ in range(int.from_bytes(body[:2], "little")):
            size = body[at]
            if body[at + 4:at + 4 + body[at + 3]] == b"PC":
                v.pc_id = body[at + 1]
            at += size + 1
    v.send(0x32, b"\0" + (1).to_bytes(2, "little") + bytes((3, v.pc_id)) + address.to_bytes(2, "little"))
    v.answer(0x31)


main()
