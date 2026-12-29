"""python3 tools/profile.py [pictures] [--drift] [--look N]: a race in the simulator (tools/sim.c): cycles of the parts of a picture and of each routine, laps and places"""
import bisect
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUILD = os.path.join(ROOT, "build")


def symbols():
    with open(os.path.join(BUILD, "race.lbl")) as f:
        return {m[1]: int(m[3], 16 if m[2] else 10) for m in re.finditer(r"^(\w+)\s*=\s*(\$?)([0-9a-f]+)\s*$", f.read(), re.M)}


def race(pictures=4000, look=14, drift=False, prg="race.prg"):
    """What the simulator prints, and the cycles a picture of each routine"""
    source, sim = os.path.join(ROOT, "tools", "sim.c"), os.path.join(BUILD, "sim")
    if not os.path.exists(sim) or os.path.getmtime(sim) < os.path.getmtime(source):
        subprocess.run(["gcc", "-O2", "-w", "-o", sim, source, "-lm"], check=True)
    names, prof = symbols(), os.path.join(BUILD, "race.prof")
    out = subprocess.run([sim, os.path.join(BUILD, prg), prof, str(pictures), str(look + 128 * drift)] + ["%s=%x" % (k, v) for k, v in names.items() if len(k) > 2], check=True, text=True, stdout=subprocess.PIPE).stdout
    places = sorted((v, k) for k, v in names.items() if k[0].islower() and v >= 0x801)
    sums = {}
    with open(prof) as f:
        for line in f:
            a, c = line.split()
            name = places[bisect.bisect(places, (int(a, 16), "~")) - 1][1]
            sums[name] = sums.get(name, 0) + float(c)
    return out, sums


if __name__ == "__main__":
    words = [int(a) for a in sys.argv[1:] if a.isdigit()]
    look = int(sys.argv[sys.argv.index("--look") + 1]) if "--look" in sys.argv else 14
    out, sums = race(words[0] if words and words[0] > 200 else 6000, look, "--drift" in sys.argv)
    print(out, end="")
    print(", ".join("%s %d" % (k, v) for k, v in sorted(sums.items(), key=lambda x: -x[1]) if v > 15))
