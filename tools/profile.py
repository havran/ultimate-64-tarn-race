"""python3 tools/profile.py make: takes copies of the memory in ue2emu (build/scene_*.bin), one and two players, at two moments.
python3 tools/profile.py [scene]: where the time of one picture goes: cycles of each routine in a simulator (tools/sim.c), without interrupts."""
import bisect
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import emu

BUILD = os.path.join(emu.ROOT, "build")
label = emu.labels("race_emu")


def make():
    with emu.Ultimate(turbo=True, reu=True) as u:
        for two in 0, 1:
            u.run("race_emu")
            u.cmd("wait 5000")
            if two:
                u.cmd("joy 2 up 100")
                u.cmd("wait 200")
            u.cmd("joy 2 fire 100")
            for k, wait in enumerate((4600, 7000)):
                u.cmd("wait %d" % wait)
                while True:
                    zero = u.read(0, 512)               # with the variables in one piece
                    if not zero[label["flip"]]:
                        break
                rest = b"".join(u.read(a, 512) for a in range(512, 65536, 512))
                m = bytearray(zero + rest)
                with open(os.path.join(BUILD, "map.bin"), "rb") as f:
                    m[0xd000:0xe000] = f.read()
                with open(os.path.join(BUILD, "scene_%d%s.bin" % (two + 1, "ab"[k])), "wb") as f:
                    f.write(m)


def symbols():
    """Where the routines begin: labels that are no numbers and have no point in the name"""
    out = {}
    with open(os.path.join(BUILD, "race_emu.lbl")) as f:
        for m in re.finditer(r"^([a-z]\w*)\s*=\s*\$([0-9a-f]+)\s*$", f.read(), re.M):
            if int(m[2], 16) >= 0x200:
                out.setdefault(int(m[2], 16), m[1])
    return out


def run(scene, entries="one_view", more=()):
    names = symbols()
    path = os.path.join(BUILD, "scene_%s.bin" % scene)
    at = [e if isinstance(e, int) else label[e] for e in (entries.split(",") if isinstance(entries, str) else entries)]
    out = subprocess.run([os.path.join(BUILD, "sim"), path, path + ".prof", ",".join("%x" % a for a in at)] + ["%x=d0" % (label["end_at"] + 1)] + list(more), timeout=20, check=True, text=True, stdout=subprocess.PIPE).stdout
    places, sums = sorted(names), {}
    with open(path + ".prof") as f:
        for line in f:
            a, c, n = line.split()
            a = int(a, 16)
            k = bisect.bisect(places, a) - 1
            name = names[places[k]]
            sums[name] = sums.get(name, 0) + int(c)
    return [int(x) for x in out.split()], sums


if __name__ == "__main__":
    if sys.argv[1:2] == ["make"]:
        make()
    else:
        for scene in sys.argv[1:] or ("1a", "1b", "2a", "2b"):
            cycles, sums = run(scene)
            print("scene %s: %d cycles = %.1f ms at 64 MHz" % (scene, cycles[0], cycles[0] / 64000))
            print("   " + ", ".join("%s %d" % (k, v) for k, v in sorted(sums.items(), key=lambda x: -x[1]) if v > 1500))
