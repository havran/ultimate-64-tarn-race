"""python3 tools/test_edge.py [--ntsc] [--track N] [--measure] [PICTURES]: in VICE: does "open" write to $d011 always in the same cycle, just behind what is seen of line 75? And "gap" always in line 66?
--measure (after build.py --measure): how many pictures came too late; no REST stops the CPU here."""
import collections
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu

ntsc = "--ntsc" in sys.argv
track = int(sys.argv[sys.argv.index("--track") + 1]) if "--track" in sys.argv else 1
count = int(next((a for a in sys.argv[1:] if a.isdigit() and int(a) > 4), 400))
program = "race_m" if "--measure" in sys.argv else "race"
names = emu.labels(program)


def registers(v):
    v.send(0x31, b"\0")
    body = v.answer(0x31)[1]
    out, p = {}, 2
    for _ in range(struct.unpack("<H", body[:2])[0]):
        size, number, value = struct.unpack("<BBH", body[p:p + 4])
        out[number] = value
        p += size + 1
    return out


def stick(v, value):                # up 1, down 2, left 4, right 8, fire 16: put into the code of read_joy
    v.write(names["read_joy"], (0xa9, 255 - value, 0xea))


with emu.Vice(os.path.join(emu.ROOT, "build", program + ".prg"), ntsc) as v:
    v.send(0x83, b"\0")
    body, p, ids = v.answer(0x83)[1], 2, {}
    for _ in range(struct.unpack("<H", body[:2])[0]):
        size, number, bits, length = struct.unpack("<BBBB", body[p:p + 4])
        ids[body[p + 4:p + 4 + length].decode()] = number
        p += size + 1
    v.run_to(names["next_frame"])
    for i in range(30):
        v.run_to(names["next_frame"])
    stick(v, 16)
    v.run_to(names["load_track"])
    stick(v, 0)
    v.write(names["track"], [track - 1])
    found, gaps = collections.Counter(), collections.Counter()
    for i in range(count):
        v.run_to(names["gap"])
        r = registers(v)
        gaps[r[ids["LIN"]], r[ids["CYC"]] // 8 * 8] += 1
        v.run_to(names["open_done"])
        r = registers(v)
        found[r[ids["LIN"]], r[ids["CYC"]]] += 1
        if r[ids["CYC"]] != 56:
            print("picture", i, "line", r[ids["LIN"]], "cycle", r[ids["CYC"]])
        if i > 200:
            stick(v, (0, 8, 0, 24, 0, 4)[i // 40 % 6])
    print("NTSC" if ntsc else "PAL", "behind the write: (line, cycle): how often", dict(found), "sprites at the edge:", v.read(names["next_y"], 8).hex(), "gap", dict(gaps))
    if program == "race_m":
        d = v.read(names["longs"], 4)
        print("too late:", d[0] | d[1] << 8, "of", d[2] | d[3] << 8)
